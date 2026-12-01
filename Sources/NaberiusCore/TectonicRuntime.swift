import Foundation
import CryptoKit
import Darwin

public struct TectonicIdentity:Codable,Equatable,Sendable {
    public let url:URL
    public let version:String
    public let sha256:String
    public let bundled:Bool
}
public enum TectonicRuntime {
    public static var bundledURL:URL? {
        guard Bundle.main.bundleURL.pathExtension=="app" else{return nil}
        return Bundle.main.resourceURL?.appendingPathComponent("Engine/tectonic")
    }
    public static var cacheDirectory:URL {FileManager.default.urls(for:.cachesDirectory,in:.userDomainMask)[0].appendingPathComponent("TectonicProject.Tectonic")}
    public static func digest(_ data:Data)->String {SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()}
    private struct Manifest:Decodable {let version:String;let sha256:String}
    /// Expensive validation runs off the UI actor. The remembered identity is
    /// reused only while file identity, size and modification dates stay equal.
    public static func inspect(_ url:URL)async throws->TectonicIdentity {try await Inspector.shared.inspect(url)}
    @concurrent static func validate(_ original:URL)async throws->TectonicIdentity {
        try Task.checkCancellation()
        let url=physicalURL(original)
        let values=try url.resourceValues(forKeys:[.fileSizeKey,.isRegularFileKey])
        guard values.isRegularFile==true,let size=values.fileSize,(32...128*1024*1024).contains(size),FileManager.default.isExecutableFile(atPath:url.path) else {
            throw NabError.invalid(L10n.text("Selecciona un ejecutable Tectonic válido para Apple Silicon."))
        }
        let data=try Data(contentsOf:url,options:.mappedIfSafe)
        guard supportsAppleSilicon(data.prefix(4096)) else{throw NabError.invalid(L10n.text("El motor no es un ejecutable macOS compatible con Apple Silicon."))}
        let sha=digest(data),bundled=bundledURL.map{physicalURL($0).path}==url.path
        var manifest:Manifest?
        if bundled {
            let bytes=try Data(contentsOf:url.deletingLastPathComponent().appendingPathComponent("manifest.json"))
            manifest=try JSONDecoder().decode(Manifest.self,from:bytes)
            guard manifest?.sha256==sha else{throw NabError.invalid(L10n.text("El motor incluido no supera la comprobación de integridad. Vuelve a instalar Naberius."))}
        }
        let output=try await versionOutput(url)
        guard let match=output.range(of:#"^Tectonic (0\.(?:1[5-9]|[2-9][0-9])\.[0-9]+)"#,options:.regularExpression) else {
            throw NabError.invalid(L10n.text("No se pudo verificar una versión compatible de Tectonic (0.15 o posterior)."))
        }
        let version=String(output[match]).replacingOccurrences(of:"Tectonic ",with:"")
        if let manifest,manifest.version != version {throw NabError.invalid(L10n.text("La versión del motor incluido no coincide con su manifiesto."))}
        return TectonicIdentity(url:url,version:version,sha256:sha,bundled:bundled)
    }
    static func supportsAppleSilicon(_ data:Data)->Bool {
        let bytes=Array(data)
        func word(_ offset:Int,little:Bool)->UInt32 {
            guard offset+4<=bytes.count else{return 0}
            return (0..<4).reduce(0){$0 | UInt32(bytes[offset+$1]) << (little ? $1*8 : (3-$1)*8)}
        }
        guard bytes.count>=12 else{return false}
        if word(0,little:true)==0xfeedfacf {return word(4,little:true)==0x0100000c}
        let magic=word(0,little:false)
        guard magic==0xcafebabe || magic==0xcafebabf else{return false}
        let count=Int(word(4,little:false)),stride=magic==0xcafebabe ? 20 : 32
        guard count<=32,8+count*stride<=bytes.count else{return false}
        return (0..<count).contains{word(8+$0*stride,little:false)==0x0100000c}
    }
    @concurrent private static func versionOutput(_ engine:URL)async throws->String {
        let work=FileManager.default.temporaryDirectory.appendingPathComponent("Naberius-Engine-"+UUID().uuidString)
        try FileManager.default.createDirectory(at:work,withIntermediateDirectories:true)
        defer{try? FileManager.default.removeItem(at:work)}
        let output=work.appendingPathComponent("version.txt")
        FileManager.default.createFile(atPath:output.path,contents:nil)
        let handle=try FileHandle(forWritingTo:output);defer{try? handle.close()}
        let process=Process();process.executableURL=URL(fileURLWithPath:"/usr/bin/sandbox-exec")
        process.arguments=["-p",TemplateSandbox.profile(engine:engine,root:work,allowNetwork:false),engine.path,"--version"]
        process.environment=environment(temporary:work)
        process.standardOutput=handle;process.standardError=handle
        return try await withTaskCancellationHandler {
            try process.run()
            let clock=ContinuousClock(),deadline=clock.now.advanced(by:.seconds(4))
            do {
                while process.isRunning {
                    try Task.checkCancellation()
                    guard clock.now<deadline else{throw NabError.invalid(L10n.text("El motor no respondió a la comprobación de versión."))}
                    try await Task.sleep(for:.milliseconds(40))
                }
                let file=try FileHandle(forReadingFrom:output);defer{try? file.close()}
                let text=String(decoding:try file.read(upToCount:4096) ?? Data(),as:UTF8.self).trimmingCharacters(in:.whitespacesAndNewlines)
                guard process.terminationStatus==0 else{throw NabError.invalid(L10n.text("El motor no pudo iniciarse en este Mac.")+" "+String(text.prefix(512)))}
                return text
            } catch {
                if process.isRunning {process.terminate()};process.waitUntilExit();throw error
            }
        } onCancel:{if process.isRunning {process.terminate()}}
    }
    static func physicalURL(_ url:URL)->URL {
        url.path.withCString {path in
            guard let resolved=realpath(path,nil) else{return url}
            defer{free(resolved)}
            return URL(fileURLWithPath:String(cString:resolved))
        }
    }
    static func environment(temporary:URL,cache:URL?=nil)->[String:String] {
        ["PATH":"/usr/bin:/bin","HOME":FileManager.default.homeDirectoryForCurrentUser.path,
         "TMPDIR":temporary.path+"/","LANG":"en_US.UTF-8","TECTONIC_CACHE_DIR":(cache ?? cacheDirectory).path,
         "TECTONIC_UNTRUSTED_MODE":"1","openin_any":"p","openout_any":"p"]
    }
    private actor Inspector {
        static let shared=Inspector()
        private var values:[URL:(String,TectonicIdentity)]=[:]
        func inspect(_ url:URL)async throws->TectonicIdentity {
            let resolved=TectonicRuntime.physicalURL(url),attributes=try FileManager.default.attributesOfItem(atPath:resolved.path)
            // Include the manifest metadata so repairing/replacing it is revalidated too.
            let manifest=try? FileManager.default.attributesOfItem(atPath:resolved.deletingLastPathComponent().appendingPathComponent("manifest.json").path)
            let stamp=[attributes[.size],attributes[.modificationDate],attributes[.creationDate],attributes[.systemFileNumber],manifest?[.size],manifest?[.modificationDate]].map{String(describing:$0)}.joined(separator:"|")
            if let cached=values[resolved],cached.0==stamp {return cached.1}
            let result=try await TectonicRuntime.validate(resolved)
            if values.count>=8 {values.removeAll()}
            values[resolved]=(stamp,result);return result
        }
    }
}
