import AppKit
import Testing
@testable import Naberius
@testable import NaberiusCore

@MainActor struct FormattingIdentityTests {
    @Test(arguments:[BlockStyle.heading1,BlockStyle.bullet,BlockStyle.numbered])
    func stylingKeepsUntouchedParagraphsAndTheirNotes(_ style:BlockStyle)throws {
        _=NSApplication.shared
        let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let session=Session(supportDirectory:folder,preferences:UserDefaults(suiteName:UUID().uuidString))
        defer{session.autosaveForTestingCleanup();try? FileManager.default.removeItem(at:folder)}
        session.new();session.setAutomaticPreview(false)
        let leading=Block("Párrafo que recibe estilo"),trailing=Block()
        let note=ReviewNote(anchor:.block,targetID:trailing.id,text:"Escribir la conclusión aquí")
        session.mutate{$0.blocks=[leading,trailing];$0.reviewNotes=[note]}
        session.undo.removeAllActions()
        let editor=NativeTextView(frame:NSRect(x:0,y:0,width:600,height:800));editor.session=session
        editor.textStorage?.setAttributedString(RichText.attributed(try #require(session.document),citations:CitationOutput()))
        editor.setSelectedRange(NSRange(location:0,length:leading.text.utf16.count))
        editor.applyStyle(style)
        let formatted=try #require(session.document)
        #expect(formatted.blocks.map(\.id)==[leading.id,trailing.id])
        #expect(formatted.blocks[0].style==style)
        #expect(formatted.blocks[1]==trailing)
        #expect(note.blockID(in:formatted)==trailing.id)
        #expect(formatted.blocks[0].runs==leading.runs)
        session.undo.undo()
        #expect(session.document?.blocks==[leading,trailing])
        session.undo.redo()
        #expect(session.document?.blocks.map(\.id)==[leading.id,trailing.id])
    }
    @Test func stylingAMultilineBlockUsesItsSemanticIdentity()throws {
        _=NSApplication.shared
        let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let session=Session(supportDirectory:folder,preferences:UserDefaults(suiteName:UUID().uuidString))
        defer{session.autosaveForTestingCleanup();try? FileManager.default.removeItem(at:folder)}
        session.new();session.setAutomaticPreview(false)
        let multiline=Block("A\nB"),untouched=Block("Siguiente")
        session.mutate{$0.blocks=[multiline,untouched]}
        let editor=NativeTextView();editor.session=session
        editor.textStorage?.setAttributedString(RichText.attributed(try #require(session.document),citations:CitationOutput()))
        editor.setSelectedRange(NSRange(location:2,length:0))
        editor.applyStyle(.heading1)
        #expect(session.document?.blocks.map(\.id)==[multiline.id,untouched.id])
        #expect(session.document?.blocks[0].style == .heading1)
        #expect(session.document?.blocks[1]==untouched)
        #expect(session.document?.blocks[0].text=="A\nB")
    }

}
