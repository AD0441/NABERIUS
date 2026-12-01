import Foundation
import Testing
@testable import NaberiusCore

struct EditorialRelocationTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"] == "1"))
    func `relocated editorial ZIP composes offline with its own fonts and resources`()async throws {
        let engine=TectonicRuntime.physicalURL(try #require(Composer.detectedEngine()))
        var document=NabDocument.example
        var equation=AcademicNode(.equation);equation.math.operation = .fraction;equation.math.first="α + β";document.insert(equation)
        let original=document,prepared=try await EditorialExport.prepare(document)
        let root=TectonicRuntime.physicalURL(FileManager.default.temporaryDirectory).appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)
        defer{try? FileManager.default.removeItem(at:root)}
        let zip=root.appendingPathComponent("editorial.zip"),moved=root.appendingPathComponent("another-folder")
        try await prepared.archive(to:zip);await prepared.discard()
        let unzip=Process();unzip.executableURL=URL(fileURLWithPath:"/usr/bin/ditto");unzip.arguments=["-x","-k",zip.path,moved.path];try unzip.run();unzip.waitUntilExit();#expect(unzip.terminationStatus==0)
        let pdf=try await Composer.run(engine:engine,work:moved,allowNetwork:false,isolationRoot:moved,timeLimit:30)
        #expect(try Data(contentsOf:pdf.pdf).starts(with:Data("%PDF".utf8)))
        #expect(document==original)
        #expect(FileManager.default.fileExists(atPath:moved.appendingPathComponent("NABERIUS-EXPORT.json").path))
    }
}
