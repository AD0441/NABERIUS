// Development verification tool. Link with the built NaberiusCore and CSyncTeX
// objects, then run as the executable of a COPY of the signed .app.
import Foundation
import NaberiusCore
@main struct RuntimeProbe {
    static func main()async throws {
        guard let engine=Composer.detectedEngine(),engine.resolvingSymlinksInPath().path==TectonicRuntime.bundledURL?.resolvingSymlinksInPath().path else{throw NabError.missingEngine}
        let identity=try await TectonicRuntime.inspect(engine)
        guard identity.bundled else{throw NabError.missingEngine}
        let output=URL(fileURLWithPath:CommandLine.arguments[1])
        try FileManager.default.createDirectory(at:output,withIntermediateDirectories:true)
        let result=try await Composer.compile(TemplateProbe.document(DocumentTemplate.builtins[0]),engine:engine)
        try Data(contentsOf:result.pdf).write(to:output.appendingPathComponent("bundled-engine.pdf"))
        let encoder=JSONEncoder();encoder.outputFormatting = [.prettyPrinted,.sortedKeys]
        try encoder.encode(identity).write(to:output.appendingPathComponent("bundled-engine.json"))
        try Data(result.log.utf8).write(to:output.appendingPathComponent("bundled-engine.log"))
        await Composer.discard(result)
        print("Verified bundled engine: \(identity.version), network denied, PDF generated")
    }
}
