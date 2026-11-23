import SwiftUI
import NaberiusCore

/// A nonmodal panel keeps the writing surface and its correction tools available.
struct DocumentReviewView:View {
    @Bindable var session:Session
    @State private var selection:String?
    init(session:Session) {
        self.session=session
        _selection=State(initialValue:session.review?.findings.first.map{"local:"+$0.id} ?? session.compositionReview?.findings.first.map{"tex:"+$0.id})
    }
    private var selected:(ReviewDiagnostic,Bool)? {
        if let selection,selection.hasPrefix("local:"),let item=session.review?.findings.first(where:{"local:"+$0.id==selection}) {return (item,false)}
        if let selection,selection.hasPrefix("tex:"),let item=session.compositionReview?.findings.first(where:{"tex:"+$0.id==selection}) {return (item,true)}
        return nil
    }
    var body:some View {
        VStack(spacing:0) {
            HStack(spacing:12) {
                Text(L10n.text("Revisar documento")).font(.headline)
                if session.reviewing {ProgressView().controlSize(.small)}
                Spacer()
                Button(L10n.text("Volver a revisar")){session.refreshReview()}.disabled(session.reviewing)
                Button(L10n.text("Actualizar PDF")){session.compile(presentProof:false)}.disabled(session.compiling)
                Button {session.showReview=false} label:{Image(systemName:"xmark")}.buttonStyle(.plain).help(L10n.text("Cerrar revisión"))
            }.padding(.horizontal,20).padding(.vertical,12)
            Divider()
            HStack(spacing:0) {
                List(selection:$selection) {
                    Section {
                        if let review=session.review {
                            Text(L10n.format("Versión %@ · reglas locales",review.version)).font(.caption).foregroundStyle(.secondary)
                            if session.reviewIsStale {Text(L10n.text("Hay cambios. Vuelve a revisar.")).font(.caption).foregroundStyle(.secondary)}
                            if review.findings.isEmpty {Text(session.reviewIsStale ? L10n.text("Resultados anteriores") : L10n.text("Sin incidencias en estas comprobaciones.")).font(.callout)}
                            ForEach(review.findings) {item in row(item).tag("local:"+item.id)}
                        } else {Text(L10n.text("Comprobando el documento…")).foregroundStyle(.secondary)}
                    } header:{Text(L10n.text("Documento"))}
                    Section {
                        if let result=session.compositionReview {
                            Text(L10n.format("Versión %@ · composición LaTeX",result.version)).font(.caption).foregroundStyle(.secondary)
                            if session.compositionReviewIsStale {Text(L10n.text("PDF anterior a los cambios. Actualízalo para verificar.")).font(.caption).foregroundStyle(.secondary)}
                            if result.findings.isEmpty {Text(L10n.text("Sin avisos reconocidos en el registro.")).font(.callout)}
                            ForEach(result.findings) {item in row(item).tag("tex:"+item.id)}
                        } else {Text(L10n.text("Actualiza el PDF para comprobar la composición.")).font(.callout).foregroundStyle(.secondary)}
                    } header:{Text(L10n.text("Última composición"))}
                }.listStyle(.inset).frame(minWidth:220,idealWidth:280,maxWidth:320)
                Divider()
                ScrollView {
                    VStack(alignment:.leading,spacing:12) {
                        if let (item,tex)=selected {
                            Text(item.title).font(.headline)
                            Text(item.detail).textSelection(.enabled)
                            let stale=tex ? session.compositionReviewIsStale : session.reviewIsStale
                            if stale {Text(L10n.text("Este aviso corresponde a una versión anterior. Vuelve a comprobar antes de localizarlo.")).foregroundStyle(.secondary)}
                            else if let target=item.target {
                                Button(actionLabel(target)){session.locateReviewFinding(item,fromComposition:tex)}
                            } else {Text(L10n.text("No hay una ubicación editable comprobada para este aviso.")).font(.caption).foregroundStyle(.secondary)}
                            if tex {
                                if session.canPrepareResources {Button(L10n.text("Preparar recursos…")){session.showResourcePreparation()}}
                                if !item.evidence.isEmpty {Text(item.evidence).font(.system(size:11,design:.monospaced)).textSelection(.enabled)}
                            }
                        } else {
                            Text(L10n.text("Selecciona un aviso")).font(.headline)
                            Text(L10n.text("Localiza su origen, corrige el documento y vuelve a comprobar. La revisión usa reglas locales; no modifica ni fusiona tus datos.")).foregroundStyle(.secondary)
                        }
                        if let result=session.compositionReview {
                            DisclosureGroup(L10n.text("Ver registro de composición")) {
                                Text(result.log.isEmpty ? L10n.text("El proceso terminó sin generar un registro.") : result.log).font(.system(size:11,design:.monospaced)).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading)
                            }
                        }
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(16)
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
            }
        }.frame(height:300).background(Color(nsColor:.windowBackgroundColor))
        .onChange(of:session.review?.findings){_,_ in selectAvailableFinding()}
        .onChange(of:session.compositionReview?.findings){_,_ in selectAvailableFinding()}
        .sheet(item:$session.reviewReference) {request in
            ReferenceForm(reference:request.reference) {reference in
                session.saveReviewReference(reference,documentID:request.documentID)
            }
        }
    }

    private func selectAvailableFinding() {
        if selected == nil {selection=session.review?.findings.first.map{"local:"+$0.id} ?? session.compositionReview?.findings.first.map{"tex:"+$0.id}}
    }
    private func row(_ item:ReviewDiagnostic)->some View {
        Label {Text(item.title).lineLimit(2)} icon:{Image(systemName:item.severity == .error ? "exclamationmark.circle" : "exclamationmark.triangle").foregroundStyle(item.severity == .error ? Color.red : Color.secondary)}.padding(.vertical,3)
    }
    private func actionLabel(_ target:ReviewDiagnostic.Target)->String {
        if case .reference=target {return L10n.text("Editar referencia…")}
        return L10n.text("Localizar en el documento")
    }
}
