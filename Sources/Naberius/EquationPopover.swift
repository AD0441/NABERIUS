import AppKit
import SwiftUI
import NaberiusCore

extension NativeTextView:NSPopoverDelegate {
    func editEquation(_ id:UUID) {
        guard let session,!session.showProof,session.document?.nodes.contains(where:{$0.id==id && $0.kind == .equation})==true else{return}
        finishTableEditing();finishEquationEditing()
        guard let rect=equationRect(id) else{return}
        equationReturnSelection=selectedRange();equationDocumentID=session.document?.id;editingEquationID=id
        session.selectedNode=id;session.inspector=false
        scrollToVisible(rect.insetBy(dx:0,dy:-12))
        let popover=NSPopover();popover.behavior = .semitransient;popover.delegate=self
        popover.contentViewController=NSHostingController(rootView:EquationEditorView(session:session,nodeID:id,finish:{[weak self] in self?.finishEquationEditing()}))
        popover.contentSize=NSSize(width:570,height:590);equationPopover=popover
        popover.show(relativeTo:rect,of:self,preferredEdge:.maxY)
    }
    private func equationRect(_ id:UUID)->NSRect? {
        guard let storage=textStorage,let layoutManager,let container=textContainer else{return nil}
        var location:NSRange?
        storage.enumerateAttribute(NSAttributedString.Key("nab.node"),in:NSRange(location:0,length:storage.length)){value,range,stop in
            if value as? String == id.uuidString {location=range;stop.pointee=true}
        }
        guard let location else{return nil}
        let glyph=layoutManager.glyphRange(forCharacterRange:location,actualCharacterRange:nil)
        guard layoutManager.textContainer(forGlyphAt:glyph.location,effectiveRange:nil) === container else{return nil}
        return layoutManager.boundingRect(forGlyphRange:glyph,in:container).offsetBy(dx:textContainerOrigin.x,dy:textContainerOrigin.y)
    }
    func positionEquationEditor() {
        guard equationPopover != nil,let id=editingEquationID else{return}
        guard session?.document?.id==equationDocumentID,session?.showProof != true,let rect=equationRect(id) else{finishEquationEditing();return}
        equationPopover?.positioningRect=rect
    }
    func finishEquationEditing() {
        guard let popover=equationPopover else{return}
        let restore=session?.document?.id==equationDocumentID
        equationPopover=nil;editingEquationID=nil;popover.close()
        if restore {let length=string.utf16.count,location=min(equationReturnSelection.location,length);setSelectedRange(NSRange(location:location,length:min(equationReturnSelection.length,length-location)));window?.makeFirstResponder(self)}
    }
    func popoverDidClose(_ notification:Notification) {equationPopover=nil;editingEquationID=nil}
}
