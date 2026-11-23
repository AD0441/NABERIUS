import AppKit
import NaberiusCore
import Testing
@testable import Naberius

@MainActor
struct ColumnEditorTests {
    @Test func `native columns share text and selection in reading order`() throws {
        _=NSApplication.shared
        let template=try #require(DocumentTemplate.builtins.first{$0.id=="article-two-columns"})
        let first=NativeTextView(frame:NSRect(x:0,y:0,width:780,height:1050))
        let manager=try #require(first.layoutManager)
        let pages=ColumnPages(first:first)
        pages.resize(width:780,template:template)
        var document=NabDocument(template:template)
        document.blocks=(1...95).map {i in Block("Párrafo \(i). "+String(repeating:"Texto de prueba con lectura de izquierda a derecha. ",count:5))}
        first.textStorage?.setAttributedString(RichText.attributed(document,citations:CitationOutput()))
        let second=try #require(pages.editors.dropFirst().first)
        let left=manager.glyphRange(for:try #require(first.textContainer))
        let right=manager.glyphRange(for:try #require(second.textContainer))
        #expect(left.length>0)
        #expect(right.length>0 && right.location==NSMaxRange(left))
        #expect(first.frame.maxX<second.frame.minX)
        #expect(first.frame.minY==second.frame.minY)
        let rightCharacter=manager.characterIndexForGlyph(at:right.location)
        #expect(pages.editor(for:rightCharacter)===second)
        second.setSelectedRange(NSRange(location:rightCharacter,length:0))
        #expect(first.selectedRange()==second.selectedRange())
        second.insertText("Editado ",replacementRange:second.selectedRange())
        #expect((first.string as NSString).substring(with:NSRange(location:rightCharacter,length:8))=="Editado ")
        let final=try #require(pages.editor(for:first.string.utf16.count-1))
        #expect(final.frame.minY>second.frame.minY)
        let restored=pages.returnFirstEditor()
        #expect(restored===first)
        #expect(manager.textContainers.count==1)
        #expect(first.string.contains("Editado "))
    }

    @Test func `deleting content removes surplus pages and preserves column selection`() throws {
        _ = NSApplication.shared
        let template = try #require(DocumentTemplate.builtins.first { $0.id == "article-two-columns" })
        let first = NativeTextView()
        let pages = ColumnPages(first: first)
        pages.resize(width: 780, template: template)
        var document = NabDocument(template: template)
        document.blocks = (1...80).map { Block("Párrafo \($0). " + String(repeating: "Texto de prueba. ", count: 35)) }
        first.textStorage?.setAttributedString(RichText.attributed(document, citations: CitationOutput()))
        _ = pages.editor(for: first.string.utf16.count - 1)
        #expect(pages.editors.count > 2)
        document.blocks = [Block("Contenido breve.")]
        first.textStorage?.setAttributedString(RichText.attributed(document, citations: CitationOutput()))
        first.setSelectedRange(NSRange(location: 4, length: 3))
        pages.reconcilePages()
        #expect(pages.editors.count == 2)
        #expect(first.layoutManager?.textContainers.count == 2)
        #expect(first.selectedRange() == NSRange(location: 4, length: 3))
    }

    @Test func `a tall table fits its column without blocking subsequent text`() throws {
        _ = NSApplication.shared
        let template = try #require(DocumentTemplate.builtins.first { $0.id == "article-two-columns" })
        let first = NativeTextView()
        let pages = ColumnPages(first: first)
        pages.resize(width: 420, template: template)
        var document = NabDocument(template: template)
        document.blocks = [Block("Before table")]
        var table = AcademicNode(.table)
        table.rows = (0..<9).map { [String(repeating: "Long cell text ", count: 30), String($0)] }
        table.normalizeTableIdentity()
        document.insert(table)
        document.blocks.append(Block("End of document"))
        first.textStorage?.setAttributedString(RichText.attributed(document, citations: CitationOutput()))
        let target = try #require(pages.editor(for: first.string.utf16.count - 1))
        let manager = try #require(first.layoutManager)
        let glyph = manager.glyphIndexForCharacter(at: first.string.utf16.count - 1)
        #expect(manager.textContainer(forGlyphAt: glyph, effectiveRange: nil) === target.textContainer)
        #expect(manager.glyphRange(for: try #require(target.textContainer)).length > 0)
    }

    @Test func `edits undo and archive reopening survive a switch from columns to continuous`() throws {
        _ = NSApplication.shared
        let session = Session(supportDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),
                              preferences: UserDefaults(suiteName: UUID().uuidString))
        defer { session.autosaveForTestingCleanup(); try? FileManager.default.removeItem(at: session.support) }
        let template = try #require(DocumentTemplate.builtins.first { $0.id == "article-two-columns" })
        session.new(template: template)
        session.setAutomaticPreview(false)
        session.undo.groupsByEvent = false
        session.mutate(registerUndo: false) {
            $0.blocks = (1...40).map { Block("Párrafo \($0). " + String(repeating: "Texto de prueba. ", count: 20)) }
        }
        let scroll = EditorScrollView(frame: NSRect(x: 0, y: 0, width: 780, height: 900))
        let first = NativeTextView()
        let coordinator = NativeEditor.Coordinator(session)
        first.session = session
        first.delegate = coordinator
        scroll.primaryEditor = first
        scroll.documentView = first
        let editor = NativeEditor(session: session)
        editor.configure(first, in: scroll, coordinator: coordinator)
        let pages = try #require(scroll.columnPages)
        let second = pages.editors[1]
        let manager = try #require(first.layoutManager)
        let range = manager.glyphRange(for: try #require(second.textContainer))
        let character = manager.characterIndexForGlyph(at: range.location)
        second.setSelectedRange(NSRange(location: character, length: 0))
        let original = try #require(session.document)
        session.undo.beginUndoGrouping()
        second.insertText("Editado ", replacementRange: second.selectedRange())
        session.undo.endUndoGrouping()
        #expect(session.document?.blocks != original.blocks)
        editor.configure(first, in: scroll, coordinator: coordinator)
        session.undo.undo()
        editor.configure(first, in: scroll, coordinator: coordinator)
        #expect(session.document?.blocks == original.blocks)
        session.undo.redo()
        editor.configure(first, in: scroll, coordinator: coordinator)
        let edited = try #require(session.document)
        #expect(edited.blocks != original.blocks)
        #expect(try NabArchive.decode(NabArchive.encode(edited)).blocks == edited.blocks)
        session.pageMode = false
        editor.configure(first, in: scroll, coordinator: coordinator)
        #expect(scroll.columnPages == nil)
        #expect(first.layoutManager?.textContainers.count == 1)
        #expect(RichText.blocks(first.attributedString()).map(\.text) == edited.blocks.map(\.text))
        session.pageMode = true
        editor.configure(first, in: scroll, coordinator: coordinator)
        #expect(scroll.columnPages != nil)
        #expect(session.document?.blocks == edited.blocks)
    }

}
