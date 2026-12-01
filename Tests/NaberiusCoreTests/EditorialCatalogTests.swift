import Foundation
import PDFKit
import Testing
@testable import NaberiusCore

struct EditorialCatalogTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_CATALOG_FIXTURE"] != nil))
    func `five editorial formats retain originals and report actual local proof results`()async throws {
        let source=URL(fileURLWithPath:try #require(ProcessInfo.processInfo.environment["NABERIUS_CATALOG_FIXTURE"]))
        let templates=try JSONDecoder().decode([DocumentTemplate].self,from:Data(contentsOf:source)).filter{$0.package != nil}
        #expect(templates.count==5)
        let engine=try await TectonicRuntime.inspect(try #require(Composer.detectedEngine()))
        let output=URL(fileURLWithPath:ProcessInfo.processInfo.environment["NABERIUS_RUNTIME_CAPTURE_DIR"] ?? FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path)
        let store=TemplateProofStore(directory:output.appendingPathComponent("editorial-proofs"))
        var reports:[[String:String]]=[]
        for template in templates {
            let original=template.package
            let result=try await store.generate(template,engine:engine)
            #expect(template.package==original)
            if template.name.hasPrefix("cjs") {
                #expect(result.status == .failed || result.status == .needsResources)
                #expect(result.log.contains("cjs-rcs") || result.detail.contains("cjs-rcs"))
            } else {#expect(result.status == .ready)}
            reports.append(["template":template.name,"status":result.status.rawValue,"detail":result.detail,"key":result.key])
            if result.status == .ready {
                let url=await store.pdfURL(result)
                #expect(PDFDocument(url:url)?.string?.contains("Fin del documento") == true)
            }
        }
        try FileManager.default.createDirectory(at:output,withIntermediateDirectories:true)
        try JSONSerialization.data(withJSONObject:reports,options:[.prettyPrinted,.sortedKeys]).write(to:output.appendingPathComponent("editorial-results.json"))
    }
}
