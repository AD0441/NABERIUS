import SwiftUI
import NaberiusCore

struct LaTeXResourcesView: View {
    let session: Session
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(L10n.text("Preparar recursos de LaTeX")).font(.headline)
            Text(L10n.text("Tectonic descargará los paquetes y las fuentes que necesiten este documento y las estructuras matemáticas habituales de su plantilla. Después comprobará el PDF sin conexión."))
                .fixedSize(horizontal: false, vertical: true)
            Text(L10n.text("Esta preparación utiliza conexión a Internet y guarda los recursos en este Mac."))
                .font(.callout).foregroundStyle(.secondary)
            if let failure = session.failedComposition {
                Text(failure.summary).font(.callout).textSelection(.enabled)
            }
            HStack {
                Button(L10n.text("Preparar y reintentar")) {
                    dismiss()
                    session.prepareLaTeXResources()
                }.buttonStyle(.borderedProminent).disabled(session.compiling)
                Button(L10n.text("Volver al documento")) { dismiss() }
            }
            Spacer()
        }.padding(22)
    }
}

struct LaTeXRecoveryAction: View {
    let session: Session
    var body: some View {
        if session.canPrepareResources {
            Button(L10n.text("Preparar recursos…")) { session.showResourcePreparation() }
                .disabled(session.compiling)
        }
    }
}

struct CompositionSettings: View {
    let session: Session
    @Binding var enginePath: String
    @State private var showsPreparation=false
    var body: some View {
        Form {
            Text(L10n.text("Motor LaTeX")).font(.headline)
            EngineStatusView(enginePath:enginePath)
            if !enginePath.isEmpty,TectonicRuntime.bundledURL != nil {
                Button(L10n.text("Usar motor incluido")){enginePath=""}
            }
            DisclosureGroup(L10n.text("Otro motor local (avanzado)")) {
                TextField(L10n.text("Ruta a Tectonic"), text: $enginePath)
                Button(L10n.text("Seleccionar motor…")) {
                    let panel=NSOpenPanel();panel.canChooseDirectories=false
                    if panel.runModal() == .OK,let url=panel.url {enginePath=url.path}
                }
                Text(L10n.text("Naberius comprueba el formato, la arquitectura y la versión antes de componer. Deja la ruta vacía para usar el motor incluido."))
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            }
            Section(L10n.text("Recursos del documento")) {
                Text(L10n.text("Prepara las fuentes y los paquetes del documento abierto para componer después sin conexión."))
                Button(L10n.text("Preparar recursos…")) { showsPreparation=true }
                    .disabled(session.document == nil || session.compiling)
                if session.document == nil {
                    Text(L10n.text("Abre un documento para preparar los recursos de su plantilla."))
                        .font(.caption).foregroundStyle(.secondary)
                }
                if session.compiling {
                    HStack {
                        ProgressView().controlSize(.small)
                        Text(session.resourceMessage ?? L10n.text("Componiendo PDF…"))
                        Button(L10n.text("Cancelar")) { session.cancelCompile() }
                    }
                } else if let message = session.resourceMessage {
                    Text(message).font(.callout).foregroundStyle(.secondary)
                }
            }
        }.formStyle(.grouped)
            .sheet(isPresented:$showsPreparation) {
                LaTeXResourcesView(session:session).frame(width:580,height:360).tint(Brand.accent)
            }
    }
}
