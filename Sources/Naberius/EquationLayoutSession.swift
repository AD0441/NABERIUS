import Foundation
import NaberiusCore

struct EquationWidthContext:Equatable {
    let availablePT:Double
    let fontSize:Double
    let measured:EquationWidth?
    var guideWidth:Double {availablePT/fontSize*22}
    func estimate(_ size:CGSize)->EquationWidth {EquationWidth(naturalPT:size.width/22*fontSize,availablePT:availablePT)}
}
struct EquationLayoutRequest:Identifiable {
    let id=UUID()
    let documentID:UUID
    let equationID:UUID
    let version:Int
    let original:MathTerm
    let width:EquationWidthContext
    let plans:[EquationLinePlan]
}
extension Session {
    func equationWidthContext(_ node:AcademicNode)->EquationWidthContext? {
        guard let document else{return nil}
        let measured = !proofNeedsUpdate && compilation?.synchronization?.documentID==document.id && compilation?.pdf==previewURL ? compilation?.equationWidths[node.id] : nil
        let estimate=EquationColumnGeometry.estimatedWidth(template:document.template,inline:node.inline,number:node.numbered && !node.inline ? document.number(of:node.id) : nil)
        return EquationWidthContext(availablePT:measured?.availablePT ?? estimate,fontSize:document.template.fontSize,measured:measured)
    }
    func equationLayoutRequest(_ id:UUID)->EquationLayoutRequest? {
        guard let document,let node=document.nodes.first(where:{$0.id==id && $0.kind == .equation}),!node.inline,let width=equationWidthContext(node) else{return nil}
        return EquationLayoutRequest(documentID:document.id,equationID:id,version:editVersion,original:node.math.root,width:width,plans:EquationLinePlanner.plans(for:node.math.root))
    }
    func isCurrent(_ request:EquationLayoutRequest)->Bool {
        document?.id==request.documentID && editVersion==request.version && document?.nodes.contains(where:{$0.id==request.equationID && $0.kind == .equation && !$0.inline && $0.math.root==request.original})==true
    }
    @discardableResult func applyEquationLayout(_ planID:String,request:EquationLayoutRequest)->[Int]? {
        guard isCurrent(request),let plan=request.plans.first(where:{$0.id==planID}),plan.original==request.original,EquationLinePlanner.preservesContent(original:request.original,layout:plan.result) else{return nil}
        mutate(L10n.text("Distribuir ecuación en líneas")){document in
            if let index=document.nodes.firstIndex(where:{$0.id==request.equationID}) {document.nodes[index].math.root=plan.result}
        }
        return plan.selection
    }
    @discardableResult func makeEquationBlock(_ id:UUID)->Bool {
        guard document?.nodes.contains(where:{$0.id==id && $0.kind == .equation && $0.inline})==true else{return false}
        mutate(L10n.text("Pasar ecuación a bloque")){document in
            if let index=document.nodes.firstIndex(where:{$0.id==id}) {document.nodes[index].inline=false}
        }
        return true
    }
}
