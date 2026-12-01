import Foundation
import NaberiusCore

struct ReviewReferenceRequest:Identifiable {
    let documentID:UUID
    let reference:Reference
    var id:UUID {reference.id}
}

struct CompositionReview {
    let documentID:UUID
    let version:Int
    let findings:[ReviewDiagnostic]
    let log:String
}

extension Session {
    var reviewIsStale:Bool {review?.documentID != document?.id || review?.version != editVersion}
    var compositionReviewIsStale:Bool {compositionReview?.documentID != document?.id || compositionReview?.version != editVersion}
    func showDocumentReview() {
        guard document != nil else{return}
        editor?.finishEquationEditing();editor?.finishTableEditing()
        focusMode=false;showReview=true
        refreshReview()
    }
    func refreshReview() {
        reviewTask?.cancel()
        guard let document else{return}
        let version=editVersion
        reviewing=true
        reviewTask=Task {
            defer {if !Task.isCancelled {reviewing=false}}
            do {
                let result=try await DocumentReview.check(document,version:version)
                guard !Task.isCancelled,self.document?.id==document.id,editVersion==version else{return}
                review=result
            } catch {}
        }
    }
    func resetReview() {
        reviewTask?.cancel();reviewTask=nil;reviewing=false;review=nil;compositionReview=nil;showReview=false;reviewReference=nil
    }
    func recordCompositionReview(document:NabDocument,version:Int,findings:[ReviewDiagnostic],log:String,failure:String?=nil) {
        var items=findings
        if !items.contains(where:{$0.severity == .error}),let failure {items.append(.init(id:"tex-failure",severity:.error,title:L10n.text("Error de composición"),detail:failure,evidence:String(log.suffix(4000))))}
        compositionReview=CompositionReview(documentID:document.id,version:version,findings:items,log:log)
    }
    /// Navigation uses current model identity and the exact attributed object range.
    /// Stale findings have no navigation action until checked again.
    func locateReviewFinding(_ finding:ReviewDiagnostic,fromComposition:Bool=false) {
        guard !(fromComposition ? compositionReviewIsStale : reviewIsStale),let target=finding.target else{return}
        editor?.finishEquationEditing();editor?.finishTableEditing()
        switch target {
        case .reference(let id):
            guard let document,let reference=document.references.first(where:{$0.id==id}) else{return}
            reviewReference=ReviewReferenceRequest(documentID:document.id,reference:reference)
        case .block(let id):
            guard document?.blocks.contains(where:{$0.id==id})==true else{return}
            reveal(blockID:id,highlight:true)
            selectedBlock=id;selectedNode=nil
        case .node(let id,let block):
            guard document?.nodes.contains(where:{$0.id==id})==true,document?.blocks.contains(where:{$0.id==block && $0.runs.contains(where:{$0.nodeID==id})})==true else{return}
            reveal(blockID:block)
            if let editor {
                editor.attributedString().enumerateAttribute(NSAttributedString.Key("nab.node"),in:NSRange(location:0,length:editor.string.utf16.count)){value,range,stop in
                    if value as? String==id.uuidString {editor.revealRange(range);stop.pointee=true}
                }
            }
            selectedBlock=block;selectedNode=id;inspector=true
        }
    }
    func saveReviewReference(_ reference:Reference,documentID:UUID) {
        guard document?.id==documentID,document?.references.contains(where:{$0.id==reference.id})==true else{reviewReference=nil;return}
        mutate(L10n.text("Editar referencia")){document in
            if let index=document.references.firstIndex(where:{$0.id==reference.id}) {document.references[index]=reference}
        }
        refreshCitations();refreshReview();reviewReference=nil
    }
    func waitForReviewForTesting()async {await reviewTask?.value}
}
