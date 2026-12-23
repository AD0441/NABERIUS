import Foundation
import CryptoKit

public struct EditorialExport:Sendable {
    public struct File:Codable,Equatable,Sendable {public let path:String;public let bytes:Int;public let sha256:String}
    public let directory:URL
    public let main:String
    public let files:[File]
    public let licenses:[String]
    public let warnings:[String]
    @concurrent public static func prepare(_ document:NabDocument)async throws->Self {
        try Task.checkCancellation()
        let root=TectonicRuntime.physicalURL(FileManager.default.temporaryDirectory).appendingPathComponent("Naberius-editorial-"+UUID().uuidString,isDirectory:true)
        do {
            let main=try LaTeX.writeProject(document,at:root)
            let inventory=try inventory(root)
            let entry=String(main.path.dropFirst(root.path.count+1))
            let licenses=inventory.map(\.path).filter{let s=$0.lowercased();return s.contains("license") || s.contains("licence") || s.contains("copying") || s.contains("copyright")}
            var warnings=[L10n.text("No se certifica compatibilidad con arXiv ni con las normas de una revista. Comprueba el PDF y las licencias del paquete antes de enviarlo.")]
            if document.template.package != nil {warnings.append(L10n.text("Se incluyen los originales del paquete editorial, también sus ejemplos y PDF de referencia. Revisa el inventario antes de compartirlo."))}
            let manifest=Manifest(entry:entry,files:inventory,licenses:licenses,warnings:warnings)
            let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys]
            try encoder.encode(manifest).write(to:root.appendingPathComponent("NABERIUS-EXPORT.json"),options:.atomic)
            return Self(directory:root,main:entry,files:inventory,licenses:licenses,warnings:warnings)
        } catch {try? FileManager.default.removeItem(at:root);throw error}
    }
    private struct Manifest:Codable {let entry:String;let files:[File];let licenses:[String];let warnings:[String]}
    private static func inventory(_ root:URL)throws->[File] {
        guard let iterator=FileManager.default.enumerator(at:root,includingPropertiesForKeys:[.isRegularFileKey,.isSymbolicLinkKey,.fileSizeKey]) else{throw NabError.invalid(L10n.text("No se pudo revisar el proyecto editorial."))}
        var result:[File]=[],total=0
        for case let url as URL in iterator {
            try Task.checkCancellation()
            let values=try url.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey,.fileSizeKey])
            guard values.isSymbolicLink != true else{throw NabError.invalid(L10n.text("La exportación contiene un enlace simbólico."))}
            if values.isRegularFile==true {
                let absolute=TectonicRuntime.physicalURL(url).path,base=TectonicRuntime.physicalURL(root).path+"/"
                guard absolute.hasPrefix(base) else{throw NabError.invalid(L10n.text("Un recurso editorial está fuera del proyecto."))}
                let path=String(absolute.dropFirst(base.count))
                guard TemplateZIP.safePath(path),result.count<5000 else{throw NabError.invalid(L10n.text("El inventario editorial contiene rutas inválidas o demasiados archivos."))}
                let bytes=values.fileSize ?? 0;total += bytes
                guard total<=256*1024*1024,bytes<=NabArchive.maxSize else{throw NabError.invalid(L10n.text("El proyecto editorial supera el límite de exportación."))}
                let hash=SHA256.hash(data:try Data(contentsOf:url)).map{String(format:"%02x",$0)}.joined()
                result.append(File(path:path,bytes:bytes,sha256:hash))
            }
        }
        return result.sorted{$0.path<$1.path}
    }
    @concurrent public func archive(to destination:URL)async throws {
        try Task.checkCancellation()
        // Re-read hashes so the archive is exactly the project the user reviewed.
        guard try Self.inventory(directory).filter({$0.path != "NABERIUS-EXPORT.json"})==files else{throw NabError.invalid(L10n.text("El proyecto editorial cambió. Vuelve a prepararlo."))}
        let temp=directory.deletingLastPathComponent().appendingPathComponent(UUID().uuidString+".zip")
        defer{try? FileManager.default.removeItem(at:temp)}
        try Self.run("/usr/bin/ditto",["-c","-k","--norsrc","--noextattr",directory.path,temp.path])
        try Task.checkCancellation()
        try Self.run("/usr/bin/unzip",["-tqq",temp.path])
        try Task.checkCancellation()
        let archive=try Data(contentsOf:temp)
        try Task.checkCancellation()
        try archive.write(to:destination,options:.atomic)
    }
    private static func run(_ executable:String,_ arguments:[String])throws {
        let process=Process();process.executableURL=URL(fileURLWithPath:executable);process.arguments=arguments
        process.environment=["PATH":"/usr/bin:/bin","LANG":"en_US.UTF-8"]
        process.standardOutput=FileHandle.nullDevice;process.standardError=FileHandle.nullDevice
        try process.run();process.waitUntilExit()
        guard process.terminationStatus==0 else{throw NabError.invalid(L10n.text("No se pudo crear o verificar el ZIP editorial."))}
    }
    @concurrent public func discard()async {try? FileManager.default.removeItem(at:directory)}
}
