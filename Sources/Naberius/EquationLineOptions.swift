import SwiftUI
import NaberiusCore

struct EquationLineOptions:View {
    let session:Session
    let request:EquationLayoutRequest
    let finish:([Int]?)->Void
    @State private var selected=""
    @State private var size:CGSize?
    init(session:Session,request:EquationLayoutRequest,selectedPlan:String="",finish:@escaping ([Int]?)->Void) {
        self.session=session;self.request=request;self.finish=finish
        _selected=State(initialValue:selectedPlan)
    }
    private var plan:EquationLinePlan? {request.plans.first{$0.id==(selected.isEmpty ? request.plans.first?.id : selected)}}
    private var latex:String {
        var expression=MathExpression();expression.root=plan?.result ?? request.original
        return LaTeX.equation(expression)
    }
    var body:some View {
        VStack(alignment:.leading,spacing:14) {
            Text(L10n.text("Distribuir en líneas")).font(.headline)
            if !session.isCurrent(request) {
                Label(L10n.text("El documento cambió. Cierra y vuelve a abrir estas opciones."),systemImage:"info.circle").font(.callout)
            }
            if request.plans.isEmpty {
                Text(L10n.text("No hay saltos seguros entre términos completos. Edita la estructura y usa «Líneas alineadas» para distribuirla manualmente."))
                Text(L10n.text("Las fracciones, matrices y grupos se mantienen enteros.")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            } else {
                Picker(L10n.text("Distribución"),selection:Binding(get:{plan?.id ?? ""},set:{selected=$0;size=nil})) {
                    ForEach(request.plans){plan in Text(plan.label).tag(plan.id)}
                }
                QuickMathPreview(latex:latex,inline:false,guideWidth:request.width.guideWidth,height:160,report:{size=$0})
                    .id(plan?.id)
                EquationWidthLabel(width:size.map(request.width.estimate))
                Text(L10n.text("Vista orientativa con Latin Modern. La línea marca el ancho disponible; comprueba el resultado en el PDF completo."))
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
                Text(L10n.text("Solo cambia la distribución. Puedes deshacerla en una operación.")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            }
            HStack {
                Button(request.plans.isEmpty ? L10n.text("Cerrar") : L10n.text("Cancelar")){finish(nil)}.keyboardShortcut(.cancelAction)
                Spacer()
                if let plan {
                    Button(L10n.text("Aplicar")) {
                        if let selection=session.applyEquationLayout(plan.id,request:request){finish(selection)}
                    }.keyboardShortcut(.defaultAction).disabled(!session.isCurrent(request) || size==nil)
                }
            }
        }.padding(18).frame(width:520,alignment:.top)
    }
}
