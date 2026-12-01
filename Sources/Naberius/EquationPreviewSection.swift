import SwiftUI
import NaberiusCore

struct EquationPreviewSection:View {
    let session:Session
    let node:AcademicNode
    @Binding var mode:Int
    var select:([Int])->Void = {_ in}
    @State private var size:CGSize?
    @State private var request:EquationLayoutRequest?
    private var width:EquationWidthContext? {session.equationWidthContext(node)}
    var body:some View {
        VStack(alignment:.leading,spacing:8) {
            HStack {
                Picker(L10n.text("Previsualización"),selection:$mode){Text(L10n.text("Vista rápida")).tag(0);Text(L10n.text("Prueba LaTeX")).tag(1)}.pickerStyle(.segmented).labelsHidden().frame(width:235)
                Spacer()
                Button(L10n.text("Componer con LaTeX")){mode=1;session.renderEquation(node.id)}.disabled(session.renderingEquation)
                if session.renderingEquation {ProgressView().controlSize(.small)}
            }
            if mode==0 {
                QuickMathPreview(latex:LaTeX.equation(node.math),inline:node.inline,guideWidth:width?.guideWidth,report:{size=$0})
                Text(L10n.text("Latin Modern · La línea marca el ancho orientativo disponible.")).font(.caption).foregroundStyle(.secondary)
            } else if let image=session.equationImages[node.math] {
                ScrollView([.horizontal,.vertical]){Image(nsImage:image).renderingMode(.template).foregroundStyle(.primary).padding(12)}.frame(height:105)
                Text(L10n.text("Prueba individual. El PDF completo verifica la fuente y el ancho de la plantilla.")).font(.caption).foregroundStyle(.secondary)
            } else {
                Text(session.renderingEquation ? L10n.text("Componiendo con LaTeX…") : L10n.text("Compón para comprobar esta expresión con LaTeX.")).foregroundStyle(.secondary).frame(maxWidth:.infinity,minHeight:105)
            }
            if let width {
                HStack(alignment:.top) {
                    EquationWidthLabel(width:width.measured ?? size.map(width.estimate),measured:width.measured != nil)
                    Spacer(minLength:8)
                    if node.inline {
                        Button(L10n.text("Pasar a bloque")){if session.makeEquationBlock(node.id){select([])}}
                            .help(L10n.text("Las distribuciones en varias líneas se aplican a ecuaciones en bloque."))
                    } else {
                        Button(L10n.text("Distribuir en líneas…")){request=session.equationLayoutRequest(node.id)}
                            .popover(item:$request){request in EquationLineOptions(session:session,request:request,finish:{selection in if let selection{select(selection)};self.request=nil})}
                    }
                }.controlSize(.small)
            }
        }.onChange(of:node.math){size=nil}
    }
}
struct EquationWidthLabel:View {
    let width:EquationWidth?
    var measured=false
    private var reduced:Bool {(width?.scale ?? 1)<0.98}
    var body:some View {
        Label {
            if let width {
                if reduced {
                    let percent=Int((width.scale*100).rounded())
                    if measured {Text(L10n.format("LaTeX reduce la fórmula al %@ %%",percent))}
                    else {Text(L10n.format("Reducción orientativa al %@ %%",percent))}
                } else {
                    if measured {Text(L10n.text("Cabe en el ancho medido por LaTeX"))}
                    else {Text(L10n.text("Cabe en el ancho orientativo"))}
                }
            } else {Text(L10n.text("Ancho sin comprobar"))}
        } icon:{Image(systemName:reduced ? "exclamationmark.triangle" : (width==nil ? "info.circle" : "checkmark.circle")).foregroundStyle(reduced ? Color.orange : .secondary)}
            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
    }
}
