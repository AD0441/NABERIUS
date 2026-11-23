import Foundation
import Testing
@testable import NaberiusCore

struct DocumentReviewTests {
    @Test func `review finds placed broken objects and returns their exact identity`()async throws {
        var document=NabDocument()
        var broken=AcademicNode(.crossReference);broken.targetID=UUID()
        var figure=AcademicNode(.figure);figure.assetID=UUID()
        var citation=AcademicNode(.citation);citation.referenceIDs=[UUID()]
        document.blocks=[Block()];document.blocks[0].runs=[TextRun("ref",nodeID:broken.id),TextRun("fig",nodeID:figure.id),TextRun("cite",nodeID:citation.id)]
        document.nodes=[broken,figure,citation,AcademicNode(.figure)] // Unplaced objects do not produce findings.
        let original=document
        let review=try await DocumentReview.check(document,version:7)
        #expect(review.documentID==document.id && review.version==7)
        #expect(review.findings.count==3)
        #expect(review.findings.map(\.target)==[broken,figure,citation].map{.node($0.id,block:document.blocks[0].id)})
        #expect(document==original)
        let heading=Block("Heading",style:.heading1)
        document.blocks.append(heading);document.nodes[0].targetID=heading.id
        document.assets=[Asset(name:"empty",mediaType:"image/png",data:Data())];document.nodes[1].assetID=document.assets[0].id
        let updated=try await DocumentReview.check(document,version:8)
        #expect(updated.findings.count==2)
    }
    @Test func `legitimate anonymous corporate and undated works do not require DOI`()async throws {
        var document=NabDocument()
        var book=Reference();book.type="book";book.title="Obra anónima";book.publisher="Editorial"
        var report=Reference();report.type="report";report.title="Informe";report.authors="Organización Mundial";report.publisher="Organización Mundial"
        var article=Reference();article.title="Historia";article.container="Revista"
        document.references=[book,report,article]
        #expect(try await DocumentReview.check(document,version:1).findings.isEmpty)
        document.references[2].container="  "
        let findings=try await DocumentReview.check(document,version:2).findings
        #expect(findings.count==1 && findings[0].target == .reference(article.id))
        #expect(!findings[0].detail.contains("DOI"))
    }
    @Test func `duplicate candidates normalize DOI and preserve both records`()async throws {
        var document=NabDocument()
        var a=Reference();a.type="webpage";a.title="First";a.url="https://example.com";a.doi="https://doi.org/10.1234/ABC"
        var b=a;b.id=UUID();b.title="Other metadata";b.doi=" doi:10.1234/abc "
        document.references=[a,b]
        let before=document
        let result=try await DocumentReview.check(document,version:1)
        #expect(result.findings.count==1 && result.findings[0].id.hasPrefix("duplicate-"))
        #expect(result.findings[0].target == .reference(b.id))
        #expect(document==before)
        document.references[0].doi="";document.references[1].doi=""
        document.references[0].title="Historia";document.references[1].title="HISTÓRIA"
        // Title alone is not enough to identify a duplicate.
        #expect(try await DocumentReview.check(document,version:2).findings.isEmpty)
        for index in document.references.indices {document.references[index].authors="Instituto";document.references[index].year="2020"}
        #expect(try await DocumentReview.check(document,version:3).findings.count==1)
    }
    @Test func `review preserves original import warnings and cancellation is cooperative`()async throws {
        var document=NabDocument()
        var reference=Reference();reference.type="webpage";reference.title="Imported";reference.url="https://example.org"
        reference.imported=ImportedReference(format:"bibtex",entryType:"misc",key:"entry",fields:[:],original:"Original",cslData:Data("{}".utf8),snapshot:[:],warnings:["A field was retained without interpretation"])
        document.references=[reference]
        let finding=try #require(try await DocumentReview.check(document,version:1).findings.first)
        #expect(finding.id.hasPrefix("import-") && finding.target == .reference(reference.id))
        #expect(finding.detail.contains("importación original"))
        let snapshot=document
        let task=Task {try Task.checkCancellation();return try await DocumentReview.check(snapshot,version:2)}
        task.cancel()
        await #expect(throws:CancellationError.self){try await task.value}
    }
    @Test func `unlabeled inline equations cannot serve as cross reference destinations`()async throws {
        var document=NabDocument()
        var equation=AcademicNode(.equation);equation.inline=true
        var reference=AcademicNode(.crossReference);reference.targetID=equation.id
        document.blocks=[Block()];document.blocks[0].runs=[TextRun("",nodeID:equation.id),TextRun("",nodeID:reference.id)]
        document.nodes=[equation,reference]
        #expect(try await DocumentReview.check(document,version:1).findings.count==1)
        document.nodes[0].inline=false
        #expect(try await DocumentReview.check(document,version:2).findings.isEmpty)
    }
    @Test func `TeX diagnostics accept generated paths and reject guessed locations`() {
        let root=URL(fileURLWithPath:"/tmp/project/journal",isDirectory:true),id=UUID()
        let relative="naberius-source-123/\(id.uuidString).tex"
        let file=root.appendingPathComponent(relative)
        let log="""
        warning: \(relative):2: Overfull \\hbox (10.0pt too wide) in paragraph at lines 1--2
        warning: main.tex:9: Reference `missing' on page 1 undefined on input line 9.
        error: /other/\(id.uuidString).tex:1: Undefined control sequence
        Missing character: There is no Ж in font cmr10!
        warning: Could not locate a virtual/physical font for TFM "missing".
        """
        let items=CompositionDiagnostics.parse(log:log,sources:[id:file],workingDirectory:root)
        #expect(items.count==5)
        #expect(items[0].target == .block(id))
        #expect(items.dropFirst().allSatisfy{$0.target==nil})
        #expect(items[0].evidence.contains("2:"))
        #expect(CompositionDiagnostics.parse(log:log+"\n"+log,sources:[id:file],workingDirectory:root).count==5)
    }
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"]=="1"))
    func `real overflow and failed composition retain mapped diagnostics`()async throws {
        let engine=try #require(Composer.detectedEngine())
        var document=NabDocument()
        document.blocks=[Block(String(repeating:"Unbreakable",count:55))]
        let result=try await Composer.compile(document,engine:engine)
        defer {Task {await Composer.discard(result)}}
        if let evidence=ProcessInfo.processInfo.environment["NABERIUS_REVIEW_CAPTURE_DIR"] {try result.log.write(to:URL(fileURLWithPath:evidence).appendingPathComponent("overflow.log"),atomically:true,encoding:.utf8)}
        let overflow=try #require(result.diagnostics.first{$0.title==L10n.text("Contenido que desborda")})
        #expect(overflow.target == .block(document.blocks[0].id))
        // A syntactically invalid class fails after generating the immutable block map.
        var package=try TemplatePackageTests.package()
        package=try LaTeXTemplatePackage.analyze(files:package.files.map {file in
            file.path==package.plan.mainFile ? TemplateFile(path:file.path,data:Data(String(decoding:file.data,as:UTF8.self).replacingOccurrences(of:"\\begin{document}",with:"\\AtBeginDocument{\\let\\NaberiusFitMath\\UnknownReviewCommand}\\begin{document}").utf8)) : file
        },sourceName:"failed.zip")
        var invalid=TemplatePackageTests.document(package)
        invalid.blocks=[Block("Preserved document")]
        let equation=AcademicNode(.equation);invalid.insert(equation)
        let before=invalid
        let equationBlock=try #require(invalid.blocks.first(where:{$0.runs.contains(where:{$0.nodeID==equation.id})}))
        do {
            let unexpected=try await Composer.compile(invalid,engine:engine)
            await Composer.discard(unexpected);Issue.record("Expected composition failure")
        } catch let failure as CompositionFailure {
            #expect(!failure.diagnostics.isEmpty)
            #expect(failure.diagnostics.contains{$0.target == .block(equationBlock.id)})
            #expect(!failure.diagnostics.contains{$0.evidence.contains("main.tex:") && $0.target != nil})
            #expect(!failure.log.isEmpty)
        }
        #expect(invalid==before)
    }
}
