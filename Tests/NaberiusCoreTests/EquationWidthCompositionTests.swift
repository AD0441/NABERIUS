import Foundation
import PDFKit
import Testing
@testable import NaberiusCore

struct EquationWidthCompositionTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"]=="1"),arguments:[1,2,3])
    func `real TeX measures column width and distributed math keeps one number`(_ scenario:Int)async throws {
        var template=try #require(DocumentTemplate.builtins.first{$0.id=="article-two-columns"})
        if scenario==1 {template.effectiveLayout.columnCount=1}
        if scenario==3 {
            let source=#"""
            \documentclass[10pt,twocolumn]{article}
            \begin{document}
            \section{Start}
            Sample content.
            \end{document}
            """#
            template.package=try LaTeXTemplatePackage.analyze(files:[TemplateFile(path:"main.tex",data:Data(source.utf8))],sourceName:"Measured columns")
        }
        var document=NabDocument(template:template)
        document.metadata.title="Column width proof";document.blocks=[Block("Before formula.")]
        var equation=AcademicNode(.equation);equation.math.root=MathTerm("E=a+b+c+d+e+f+g+h+i+j+k+l+m+n+o+p+q+r")
        document.insert(equation)
        var reference=AcademicNode(.crossReference);reference.targetID=equation.id;document.insert(reference)
        var matrix=AcademicNode(.equation);matrix.math.root=try MathTerm(kind:.matrix).resizedGrid(rows:10,columns:2);matrix.numbered=false
        document.insert(matrix);document.blocks.append(Block("After formula."))
        document.schemaVersion=document.minimumSchemaVersion
        let engine=try #require(Composer.detectedEngine())
        let before=try await Composer.compile(document,engine:engine)
        defer{try? FileManager.default.removeItem(at:before.pdf.deletingLastPathComponent())}
        let measured=try #require(before.equationWidths[equation.id])
        #expect(measured.availablePT>100 && measured.naturalPT>measured.availablePT/2)
        #expect(before.equationWidths[matrix.id] != nil)
        if scenario==1 {#expect(measured.availablePT>400)}
        else {#expect(measured.availablePT<220 && measured.scale<1)}
        let plan=try #require(EquationLinePlanner.plans(for:equation.math.root).first{$0.aligned && $0.rows==3})
        document.nodes[0].math.root=plan.result
        document=try NabArchive.decode(NabArchive.encode(document))
        let after=try await Composer.compile(document,engine:engine)
        defer{try? FileManager.default.removeItem(at:after.pdf.deletingLastPathComponent())}
        let distributed=try #require(after.equationWidths[equation.id])
        #expect(distributed.availablePT==measured.availablePT)
        #expect(distributed.naturalPT<measured.naturalPT)
        #expect(!after.log.contains("Overfull \\hbox"))
        let pdf=try #require(PDFDocument(url:after.pdf))
        #expect(pdf.string?.contains("After formula.")==true)
        #expect(pdf.findString("(1)",withOptions:[]).count==1)
        #expect(pdf.findString("(2)",withOptions:[]).isEmpty)
        #expect(document.nodes[0].id==equation.id && document.nodes[1].targetID==equation.id)
        if let path=ProcessInfo.processInfo.environment["NABERIUS_WIDTH_CAPTURE_DIR"] {
            let directory=URL(fileURLWithPath:path)
            try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
            try Data(contentsOf:before.pdf).write(to:directory.appendingPathComponent("original-\(scenario).pdf"))
            try Data(contentsOf:after.pdf).write(to:directory.appendingPathComponent("distributed-\(scenario).pdf"))
            let values:[String:Double] = ["originalNaturalPT":measured.naturalPT,"distributedNaturalPT":distributed.naturalPT,"availablePT":measured.availablePT,"originalScale":measured.scale,"distributedScale":distributed.scale]
            try JSONSerialization.data(withJSONObject:values,options:[.prettyPrinted,.sortedKeys]).write(to:directory.appendingPathComponent("measurement-\(scenario).json"))
        }
    }
}
