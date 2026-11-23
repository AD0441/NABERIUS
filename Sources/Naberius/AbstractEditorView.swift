import SwiftUI
import NaberiusCore

struct AbstractEntry:Identifiable {
    let id:String
    let label:String
    let value:String
    let templateFieldID:String?
    let singleParagraph:Bool
}

extension Session {
    private var abstractTemplateFields:[TemplateField] {
        document?.template.package?.plan.fields.filter {
            $0.isAbstract
        } ?? []
    }
    var abstractEntries:[AbstractEntry] {
        guard let document else{return []}
        let fields=abstractTemplateFields,primary=fields.first{$0.alias == .abstract}
        let custom=fields.filter{$0.alias == .custom}
        var entries:[AbstractEntry]=[]
        if document.template.package == nil || primary != nil || custom.isEmpty {
            let label=primary?.macro == "englishabstract" ? L10n.text("Resumen en inglés") : L10n.text("Resumen / Abstract")
            entries.append(AbstractEntry(id:"metadata.abstract",label:label,value:document.metadata.abstract,templateFieldID:nil,singleParagraph:primary?.isSingleParagraphAbstract ?? false))
        }
        entries += custom.map {field in
            AbstractEntry(id:"template."+field.id,label:field.label,value:document.metadata.templateFields?[field.id] ?? field.plainValue,templateFieldID:field.id,singleParagraph:field.isSingleParagraphAbstract)
        }
        return entries
    }
    var abstractHasTemplateMapping:Bool {document != nil && (document?.template.package == nil || !abstractTemplateFields.isEmpty)}
    func showAbstractEditor() {
        guard document != nil else{return}
        sheet = .abstractEditor
    }
    func showDocumentProperties() {
        guard document != nil else{return}
        selectedNode=nil;inspector=true;focusMode=false
    }
    func updateAbstract(_ value:String,entryID:String) {
        guard let entry=abstractEntries.first(where:{$0.id==entryID}),entry.value != value else{return}
        mutate(L10n.text("Editar resumen")) {document in
            if let fieldID=entry.templateFieldID {
                if document.metadata.templateFields == nil {document.metadata.templateFields=[:]}
                document.metadata.templateFields?[fieldID]=value
            } else {document.metadata.abstract=value}
        }
    }
}

struct AbstractEditorView:View {
    let session:Session
    @FocusState private var focusedEntry:String?
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:18) {
                Text(L10n.text("El resumen se conserva con el documento. La plantilla determina su presentación en el PDF.")).font(.callout).foregroundStyle(.secondary)
                if !session.abstractHasTemplateMapping {
                    Label(L10n.text("La plantilla no tiene un campo de resumen detectado. El texto se conserva en el documento, pero no se incorpora al PDF de esta plantilla."),systemImage:"info.circle").font(.callout)
                }
                ForEach(session.abstractEntries) {entry in
                    VStack(alignment:.leading,spacing:6) {
                        Text(entry.label).font(.headline)
                        if entry.singleParagraph {Text(L10n.text("Esta plantilla presenta el resumen en un solo párrafo. Los saltos se conservan en el documento.")).font(.caption).foregroundStyle(.secondary)}
                        TextEditor(text:Binding(get:{session.abstractEntries.first(where:{$0.id==entry.id})?.value ?? entry.value},set:{session.updateAbstract($0,entryID:entry.id)}))
                            .font(.body).scrollContentBackground(.hidden).padding(8)
                            .frame(height:session.abstractEntries.count>1 ? 160 : 290)
                            .background(Color(nsColor:.textBackgroundColor),in:.rect(cornerRadius:5))
                            .overlay{RoundedRectangle(cornerRadius:5).stroke(Color(nsColor:.separatorColor),lineWidth:1)}
                            .accessibilityLabel(entry.label).focused($focusedEntry,equals:entry.id)
                    }
                }
            }.padding(22)
        }.onAppear{focusedEntry=session.abstractEntries.first?.id}
    }
}
