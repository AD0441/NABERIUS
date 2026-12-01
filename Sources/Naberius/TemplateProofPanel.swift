import SwiftUI
import PDFKit
import NaberiusCore

struct TemplateProofPanel:View {
    let template:DocumentTemplate
    @AppStorage("enginePath") private var enginePath=""
    @State private var state:TemplateProofState
    @State private var confirmPreparation=false
    @State private var showLog=false
    @State private var refresh=0
    init(template:DocumentTemplate,directory:URL) {
        self.template=template;_state=State(initialValue:TemplateProofState(directory:directory))
    }
    private struct Input:Equatable {let template:DocumentTemplate;let engine:String;let refresh:Int}
    var body:some View {
        VStack(alignment:.leading,spacing:10) {
            Divider()
            Text(L10n.text("Prueba local de composición")).font(.headline)
            Text(L10n.text("Comprueba esta plantilla con un documento sintético. Tu documento abierto se conserva.")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            if let engine=state.engine {
                Text(L10n.format("Tectonic %@ · Apple Silicon",engine.version)).font(.caption).foregroundStyle(.secondary)
            }
            if let reason=TemplateProbe.incompatible(template) {Label(reason,systemImage:"info.circle").font(.caption)}
            else if state.busy {
                HStack {ProgressView().controlSize(.small);Text(L10n.text("Comprobando plantilla…")).font(.callout);Button(L10n.text("Cancelar")){state.cancel()}}
            } else if let proof=state.proof {
                Label(proof.status == .ready ? L10n.text("PDF probado localmente") : L10n.text("Prueba pendiente de resolver"),systemImage:proof.status == .ready ? "checkmark.circle" : "exclamationmark.triangle").font(.callout)
                Text(proof.detail).font(.caption).fixedSize(horizontal:false,vertical:true)
                Text(proof.completedAt,style:.date).font(.caption).foregroundStyle(.secondary)
                if let url=state.pdf {CatalogProofPDF(url:url).frame(height:240);Button(L10n.text("Abrir prueba PDF")){NSWorkspace.shared.open(url)}}
                if !proof.log.isEmpty {Button(L10n.text("Ver registro de la prueba…")){showLog=true}}
            } else {
                Text(L10n.text("Sin prueba vigente para esta plantilla, motor y recursos.")).font(.caption).foregroundStyle(.secondary)
            }
            if !state.message.isEmpty {Text(state.message).font(.caption).textSelection(.enabled).fixedSize(horizontal:false,vertical:true)}
            HStack {
                Button(L10n.text("Probar sin conexión")){state.generate()}.disabled(state.busy || state.engine==nil || TemplateProbe.incompatible(template) != nil)
                Button(L10n.text("Comprobar estado")){refresh += 1}.disabled(state.busy)
            }
            if TemplateProbe.incompatible(template)==nil {
                Button(L10n.text("Preparar recursos y probar…")){confirmPreparation=true}.disabled(state.busy || state.engine==nil)
            }
        }
        .task(id:Input(template:template,engine:enginePath,refresh:refresh)){await state.load(template,enginePath:enginePath)}
        .onDisappear{state.cancel()}
        .sheet(isPresented:$confirmPreparation) {
            VStack(alignment:.leading,spacing:18) {
                Text(L10n.text("Preparar recursos de esta plantilla")).font(.headline)
                Text(L10n.text("Se utilizará Internet para descargar los paquetes y fuentes necesarios. Después se comprobará una prueba sin conexión, sin modificar tu documento."))
                    .fixedSize(horizontal:false,vertical:true)
                HStack {Button(L10n.text("Cancelar")){confirmPreparation=false};Spacer();Button(L10n.text("Descargar recursos y comprobar")){confirmPreparation=false;state.generate(prepare:true)}.buttonStyle(.borderedProminent)}
            }.padding(22).frame(width:500)
        }
        .sheet(isPresented:$showLog) {
            VStack(alignment:.leading) {
                Text(L10n.text("Registro de la prueba local")).font(.headline)
                ScrollView {Text(state.proof?.log ?? "").font(.system(size:11,design:.monospaced)).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading)}
                HStack {Spacer();Button(L10n.text("Cerrar")){showLog=false}}
            }.padding(20).frame(width:620,height:420)
        }
    }
}
struct CatalogProofPDF:View {
    let url:URL
    @State private var image:NSImage?
    var body:some View {
        Group {
            if let image {Image(nsImage:image).resizable().scaledToFit()}
            else {ProgressView().controlSize(.small)}
        }.frame(maxWidth:.infinity,maxHeight:.infinity).background(Color(nsColor:.underPageBackgroundColor))
        .accessibilityLabel(L10n.text("Primera página de la prueba PDF"))
        .task(id:url) {
            image=nil
            let data=await CatalogThumbnail.render(url)
            guard !Task.isCancelled else{return}
            image=data.flatMap(NSImage.init(data:))
        }
    }
}
private enum CatalogThumbnail {
    @concurrent static func render(_ url:URL)async->Data? {
        guard !Task.isCancelled,let document=PDFDocument(url:url),let page=document.page(at:0) else{return nil}
        let image=withExtendedLifetime(document){page.thumbnail(of:NSSize(width:480,height:600),for:.mediaBox)}
        guard !Task.isCancelled else{return nil}
        return image.tiffRepresentation
    }
}
struct TemplateOriginLabel:View {
    let template:DocumentTemplate
    var body:some View {
        if let path=TemplateProbe.referencePath(template) {
            Text(L10n.format("Referencia incluida: %@",path)).font(.caption).foregroundStyle(.secondary)
        } else {Text(L10n.text("Miniatura esquemática · sin PDF de referencia")).font(.caption).foregroundStyle(.secondary)}
    }
}
