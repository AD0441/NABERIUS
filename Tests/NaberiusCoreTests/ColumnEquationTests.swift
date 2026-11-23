import Foundation
import PDFKit
import Testing
@testable import NaberiusCore

struct ColumnEquationTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"] == "1"),arguments:[false,true])
    func `wide numbered and inline matrices fit the active TeX column`(_ editorial:Bool) async throws {
        var template=try #require(DocumentTemplate.builtins.first{$0.id=="article-two-columns"})
        if editorial {
            let source=#"""
            \documentclass[10pt,twocolumn]{article}
            \begin{document}
            \section{Start}
            Sample content.
            \end{document}
            """#
            template.package=try LaTeXTemplatePackage.analyze(files:[TemplateFile(path:"main.tex",data:Data(source.utf8))],sourceName:"Two-column example")
            template.layout=nil
        }
        var document=NabDocument(template:template)
        document.metadata.title="Ecuaciones en columnas"
        document.blocks=[Block("Before the wide matrices.")]
        for inline in [false,true] {
            var matrix=try MathTerm(kind:.matrix).resizedGrid(rows:2,columns:10)
            let prefix=inline ? 202000 : 101000
            matrix.children=(1...20).map{MathTerm(String(prefix+$0))}
            var equation=AcademicNode(.equation);equation.inline=inline;equation.numbered = !inline;equation.math.root=matrix
            document.insert(equation)
            document.blocks.append(Block(inline ? "After the inline matrix." : "After the numbered matrix."))
        }
        for _ in 0..<16 {document.blocks.append(Block(String(repeating:"This sample text flows into the second column. ",count:8)))}
        let archive=try NabArchive.encode(document)
        let restored=try NabArchive.decode(archive)
        let engine=try #require(Composer.detectedEngine())
        let result=try await Composer.compile(restored,engine:engine,allowNetwork:false)
        defer {try? FileManager.default.removeItem(at:result.pdf.deletingLastPathComponent())}
        #expect(!result.log.contains("Overfull \\hbox"))
        let pdf=try #require(PDFDocument(url:result.pdf))
        let page=try #require(pdf.page(at:0)),paper=page.bounds(for:.mediaBox)
        for marker in ["101001","101020","202001","202020","(1)"] {
            let selection=try #require(pdf.findString(marker,withOptions:[]).first)
            #expect(selection.pages.first==page)
            let bounds=selection.bounds(for:page)
            #expect(bounds.minX>paper.minX+10)
            #expect(bounds.maxX<paper.midX)
        }
        let flowing=pdf.findString("second column",withOptions:[])
        #expect(flowing.contains{$0.pages.first==page && $0.bounds(for:page).midX>paper.midX})
        if !editorial,let target=ProcessInfo.processInfo.environment["NABERIUS_EDITING_FIXTURE"] {
            let directory=URL(fileURLWithPath:target)
            try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
            try archive.write(to:directory.appendingPathComponent("Ecuaciones-en-columnas.nab"),options:.atomic)
        }
    }
}
