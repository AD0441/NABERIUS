import SwiftUI
import NaberiusCore

struct EngineStatusView:View {
    let enginePath:String
    @State private var identity:TectonicIdentity?
    @State private var message=""
    @State private var checking=true
    var body:some View {
        VStack(alignment:.leading,spacing:6) {
            if checking {HStack{ProgressView().controlSize(.small);Text(L10n.text("Comprobando motor local…"))}}
            else if let identity {
                Label(identity.bundled ? L10n.text("Motor incluido y verificado") : L10n.text("Motor local comprobado"),systemImage:"checkmark.circle")
                Text("Tectonic \(identity.version) · Apple Silicon").font(.caption).foregroundStyle(.secondary)
                DisclosureGroup(L10n.text("Detalles del motor")) {
                    Text(identity.url.path).font(.caption).textSelection(.enabled)
                    Text("SHA-256: "+identity.sha256).font(.system(size:10,design:.monospaced)).textSelection(.enabled)
                }
            } else {Label(message.isEmpty ? L10n.text("Motor no encontrado") : message,systemImage:"exclamationmark.triangle").font(.callout).fixedSize(horizontal:false,vertical:true)}
        }.task(id:enginePath) {
            identity=nil;message="";checking=true
            defer{checking=false}
            guard let url=Composer.detectedEngine(custom:enginePath) else{message=NabError.missingEngine.localizedDescription;return}
            do {let result=try await TectonicRuntime.inspect(url);guard !Task.isCancelled else{return};identity=result}
            catch is CancellationError {} catch {if !Task.isCancelled {message=error.localizedDescription}}
        }
    }
}
