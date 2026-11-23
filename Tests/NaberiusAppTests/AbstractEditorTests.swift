import AppKit
import PDFKit
import Testing
import NaberiusCore
@testable import Naberius

@MainActor struct AbstractEditorTests {
    private func makeSession(template:DocumentTemplate? = nil)->Session {
        _=NSApplication.shared
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let session=Session(supportDirectory:directory,preferences:UserDefaults(suiteName:UUID().uuidString))
        session.new(template:template);session.automaticPreview=false;session.undo.groupsByEvent=false
        return session
    }
    private func edit(_ session:Session,_ value:String,entryID:String) {
        session.undo.beginUndoGrouping()
        session.updateAbstract(value,entryID:entryID)
        session.undo.endUndoGrouping()
    }
    private func cleanUp(_ session:Session) {
        session.autosaveForTestingCleanup()
        try? FileManager.default.removeItem(at:session.support)
    }
    private func editorialTemplate(_ abstracts:String)throws->DocumentTemplate {
        let source="\\documentclass{article}\n\\title{Example}\n\\author{Example Author}\n\\begin{document}\n\\maketitle\n"+abstracts+"\n\\section{Introduction}\nBody.\n\\end{document}"
        var template=DocumentTemplate.builtins[0]
        template.package=try LaTeXTemplatePackage.analyze(files:[TemplateFile(path:"main.tex",data:Data(source.utf8))],sourceName:"abstract-fixture.zip")
        return template
    }
    @Test func `abstract remains reachable when an object is selected or PDF is visible`()throws {
        let session=makeSession();defer{cleanUp(session)}
        var equation=AcademicNode(.equation);equation.math.operation = .fraction
        session.mutate("Fixture",registerUndo:false){$0.insert(equation)};session.selectedNode=equation.id;session.focusMode=true
        let original=try #require(session.document)
        session.showProof=true;session.showAbstractEditor()
        #expect(session.sheet == .abstractEditor)
        #expect(session.selectedNode==equation.id)
        #expect(session.document==original)
        session.showDocumentProperties()
        #expect(session.selectedNode == nil)
        #expect(session.inspector)
        #expect(session.focusMode == false)
        #expect(session.document==original)
    }
    @Test func `abstract edits undo redo and survive archive roundtrip`()throws {
        let session=makeSession();defer{cleanUp(session)}
        let entry=try #require(session.abstractEntries.first),original=try #require(session.document)
        let value="Resumen con acentos, 50% y A & B.\nSegundo párrafo."
        edit(session,value,entryID:entry.id)
        #expect(session.document?.metadata.abstract==value)
        let restored=try NabArchive.decode(NabArchive.encode(try #require(session.document)))
        #expect(restored.metadata.abstract==value)
        #expect(restored.blocks==original.blocks)
        #expect(restored.template==original.template)
        #expect(LaTeX.source(restored).contains("50\\% y A \\& B."))
        session.undo.undo();#expect(session.document?.metadata.abstract==original.metadata.abstract)
        session.undo.redo();#expect(session.document?.metadata.abstract==value)
    }
    @Test(arguments:["\\abstract{Original abstract}","\\begin{abstract}Original abstract\\end{abstract}"])
    func `imported macro and environment abstracts update the original editorial field`(_ source:String)throws {
        let session=makeSession(template:try editorialTemplate(source));defer{cleanUp(session)}
        let entry=try #require(session.abstractEntries.first),package=session.document?.template.package
        #expect(entry.value=="Original abstract")
        #expect(session.abstractHasTemplateMapping)
        edit(session,"Updated 50% & content",entryID:entry.id)
        let restored=try NabArchive.decode(NabArchive.encode(try #require(session.document)))
        let output=LaTeX.source(restored)
        #expect(output.contains("Updated 50\\% \\& content"))
        #expect(output.contains("Original abstract") == false)
        #expect(restored.template.package==package)
    }
    @Test func `bilingual abstracts stay independent when edited`()throws {
        let template=try editorialTemplate("\\begin{englishabstract}Original English\\end{englishabstract}\n\\begin{frenchabstract}Original French\\end{frenchabstract}")
        let session=makeSession(template:template);defer{cleanUp(session)}
        let entries=session.abstractEntries
        #expect(entries.count==2)
        let english=try #require(entries.first{$0.templateFieldID == nil}),french=try #require(entries.first{$0.templateFieldID != nil})
        edit(session,"Revised English",entryID:english.id)
        edit(session,"French 50% & data",entryID:french.id)
        let restored=try NabArchive.decode(NabArchive.encode(try #require(session.document))),output=LaTeX.source(restored)
        #expect(restored.metadata.abstract=="Revised English")
        #expect(output.contains("\\begin{englishabstract}Revised English\\end{englishabstract}"))
        #expect(output.contains("\\begin{frenchabstract}French 50\\% \\& data\\end{frenchabstract}"))
        session.undo.undo()
        #expect(session.abstractEntries.first{$0.id==french.id}?.value=="Original French")
        #expect(session.document?.metadata.abstract=="Revised English")
    }
    @Test func `an unmapped abstract is retained with explicit compatibility state`()throws {
        let session=makeSession(template:try editorialTemplate(""));defer{cleanUp(session)}
        #expect(session.abstractHasTemplateMapping == false)
        let entry=try #require(session.abstractEntries.first)
        edit(session,"Stored only in document",entryID:entry.id)
        let restored=try NabArchive.decode(NabArchive.encode(try #require(session.document)))
        #expect(restored.metadata.abstract=="Stored only in document")
        #expect(LaTeX.source(restored).contains("Stored only in document") == false)
        let before=session.document
        edit(session,"Unexpected field",entryID:"template.missing")
        #expect(session.document==before)
    }
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"] == "1"))
    func `single paragraph editorial macros compose multiline abstracts without losing stored breaks`()async throws {
        let source="\\renewcommand*{\\abstract}[1]{\\noindent #1\\par}\n\\abstract{Original abstract}"
        let session=makeSession(template:try editorialTemplate(source));defer{cleanUp(session)}
        let entry=try #require(session.abstractEntries.first)
        #expect(entry.singleParagraph)
        let value="First abstract marker.\n\nSecond abstract marker."
        edit(session,value,entryID:entry.id)
        let restored=try NabArchive.decode(NabArchive.encode(try #require(session.document)))
        #expect(restored.metadata.abstract==value)
        #expect(LaTeX.source(restored).contains("\\abstract{First abstract marker. Second abstract marker.}"))
        let result=try await Composer.compile(restored,engine:try #require(Composer.detectedEngine()),allowNetwork:false)
        defer{try? FileManager.default.removeItem(at:result.pdf.deletingLastPathComponent())}
        let text=try #require(PDFDocument(url:result.pdf)?.string)
        #expect(text.contains("First abstract marker."))
        #expect(text.contains("Second abstract marker."))
    }
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"] == "1"),arguments:[false,true])
    func `edited abstracts reach the real PDF after reopening without network`(_ editorial:Bool)async throws {
        let template=editorial ? try editorialTemplate("\\begin{abstract}Original abstract\\end{abstract}") : DocumentTemplate.builtins[0]
        let session=makeSession(template:template);defer{cleanUp(session)}
        let entry=try #require(session.abstractEntries.first)
        edit(session,"Edited abstract ZETA 42.",entryID:entry.id)
        let restored=try NabArchive.decode(NabArchive.encode(try #require(session.document)))
        let result=try await Composer.compile(restored,engine:try #require(Composer.detectedEngine()),allowNetwork:false)
        defer{try? FileManager.default.removeItem(at:result.pdf.deletingLastPathComponent())}
        let pdf=try #require(PDFDocument(url:result.pdf)),text=try #require(pdf.string)
        #expect(text.contains("Edited abstract ZETA 42."))
        #expect(text.contains("Original abstract") == false)
    }
}
