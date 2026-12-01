import SwiftUI
import AppKit
import NaberiusCore

struct WritingCounts:View {
    let session:Session
    private var bodyMetrics:WritingMetrics {session.writingMetrics}
    var body:some View {
        VStack(alignment:.leading,spacing:16) {
            Text(L10n.text("Conteo de escritura")).font(.headline)
            metrics(L10n.text("Cuerpo del documento"),bodyMetrics)
            if !session.selectionText.isEmpty {Divider();metrics(L10n.text("Selección"),WritingMetrics(session.selectionText))}
            if let abstract=session.document?.metadata.abstract,!abstract.isEmpty {Divider();metrics(L10n.text("Resumen / Abstract"),WritingMetrics(abstract))}
            Text(L10n.text("El cuerpo cuenta texto de párrafos; excluye el contenido de objetos, bibliografía y texto generado.")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
        }.padding(18).frame(width:300)
    }
    private func metrics(_ title:String,_ value:WritingMetrics)->some View {
        VStack(alignment:.leading,spacing:6){Text(title).font(.subheadline.weight(.semibold));LabeledContent(L10n.text("Palabras"),value:"\(value.words)");LabeledContent(L10n.text("Caracteres"),value:"\(value.characters)");LabeledContent(L10n.text("Sin espacios"),value:"\(value.charactersWithoutSpaces)")}.monospacedDigit()
    }
}

struct CheckpointView:View {
    let session:Session
    @State private var name=""
    @State private var entries:[CheckpointStore.Entry]=[]
    @State private var damaged:[UUID]=[]
    @State private var deletingDamaged:UUID?
    @State private var busy=false
    @State private var compared:NabDocument?
    @State private var comparedName=""
    @State private var deleting:CheckpointStore.Entry?
    private var store:CheckpointStore {CheckpointStore(directory:session.support.appendingPathComponent("History"))}
    var body:some View {
        VStack(alignment:.leading,spacing:14) {
            Text(L10n.text("Guarda un momento de tu trabajo. Abrir una versión crea otra copia y conserva el documento actual en recuperación.")).foregroundStyle(.secondary)
            HStack {TextField(L10n.text("Nombre de la versión"),text:$name).textFieldStyle(.roundedBorder).onSubmit{save()};Button(L10n.text("Guardar versión")){save()}.disabled(busy || name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || name.count>100)}
            if entries.isEmpty {ContentUnavailableView(L10n.text("Aún no hay versiones"),systemImage:"clock.arrow.circlepath",description:Text(L10n.text("Guarda una antes de hacer cambios importantes.")))} else {
                List(entries){entry in HStack {
                    VStack(alignment:.leading,spacing:4){Text(entry.name).font(.headline);Text(entry.date,style:.date)+Text(" · ")+Text(entry.date,style:.time);Text(L10n.format("%@ palabras",entry.words)).font(.caption).foregroundStyle(.secondary)}
                    Spacer();Button(L10n.text("Comparar")){compare(entry)};Button(L10n.text("Abrir copia")){open(entry)};Menu{Button(L10n.text("Exportar versión .nab…")){export(entry)};Button(L10n.text("Eliminar versión"),role:.destructive){deleting=entry}}label:{Image(systemName:"ellipsis")}
                }.padding(.vertical,4)}.disabled(busy)
            }
            if !damaged.isEmpty {
                VStack(alignment:.leading,spacing:6){Text(L10n.text("Hay versiones dañadas. Las demás siguen disponibles; puedes eliminar las dañadas para liberar espacio.")).font(.caption).foregroundStyle(.secondary)
                    ScrollView {ForEach(damaged,id:\.self){id in HStack {Text(L10n.text("Versión dañada: ")+String(id.uuidString.prefix(8))).font(.caption);Spacer();Button(L10n.text("Eliminar versión")){deletingDamaged=id}}}}.frame(maxHeight:70)
                }
            }
            if let compared,let current=session.document {
                GroupBox(comparedName){VStack(alignment:.leading,spacing:6){Text(L10n.format("Palabras: %@ → %@",compared.wordCount,current.wordCount));Text(L10n.format("Objetos: %@ → %@ · Referencias: %@ → %@",compared.nodes.count,current.nodes.count,compared.references.count,current.references.count));Text(L10n.text("Comparación de cantidades; no es una comparación línea por línea.")).font(.caption).foregroundStyle(.secondary)}.frame(maxWidth:.infinity,alignment:.leading)}
            }
            if busy {ProgressView().controlSize(.small)}
            Text(L10n.text("Historial local: hasta 12 versiones y 128 MB por documento. Sigue el identificador del .nab aunque cambie de carpeta. Para otro Mac, exporta la versión .nab.")).font(.caption).foregroundStyle(.secondary)
        }.padding(22).task(id:session.document?.id){await reload()}
        .confirmationDialog(L10n.text("¿Eliminar esta versión del historial local?"),isPresented:Binding(get:{deleting != nil || deletingDamaged != nil},set:{if !$0{deleting=nil;deletingDamaged=nil}})){Button(L10n.text("Eliminar versión"),role:.destructive){if let entry=deleting{run{try await store.remove(entry);await reload()}} else if let id=deletingDamaged,let owner=session.document?.id {run{try await store.removeDamaged(documentID:owner,id:id);await reload()}};deleting=nil;deletingDamaged=nil}}
    }
    private func reload()async {guard let id=session.document?.id else{return};do{let result=try await store.inventory(for:id);if session.document?.id==id{entries=result.entries;damaged=result.damaged}}catch{session.error=error.localizedDescription}}
    private func run(_ action:@escaping ()async throws->Void){busy=true;Task{defer{busy=false};do{try await action()}catch{session.error=error.localizedDescription}}}
    private func save(){guard let document=session.document,!busy else{return};let label=name;run{try await store.save(document,name:label);if session.document?.id==document.id{name="";await reload()}}}
    private func compare(_ entry:CheckpointStore.Entry){run{let d=try await store.document(entry,asCopy:false);guard session.document?.id==entry.documentID else{return};compared=d;comparedName=entry.name}}
    private func open(_ entry:CheckpointStore.Entry){run{let d=try await store.document(entry);guard session.document?.id==entry.documentID else{return};session.openCheckpoint(d);session.sheet=nil}}
    private func export(_ entry:CheckpointStore.Entry){let panel=NSSavePanel();panel.nameFieldStringValue="Version-"+String(entry.id.uuidString.prefix(8))+".nab";guard panel.runModal() == .OK,let url=panel.url else{return};run{let d=try await store.document(entry,asCopy:false);try await WritingToolDisk.write(NabArchive.encode(d),to:url)}}
}

enum WritingToolDisk {
    @concurrent static func write(_ data:Data,to url:URL)async throws {try data.write(to:url,options:.atomic)}
    @concurrent static func markdown(_ document:NabDocument,to url:URL)async throws {try MarkdownExport(document).write(to:url,references:document.references)}
    @concurrent static func markdownPreview(_ document:NabDocument)async throws->MarkdownExport {try MarkdownExport(document)}
}

struct ReviewNotesView:View {
    let session:Session
    @State private var text=""
    @State private var editingID:UUID?
    @State private var selected=Set<UUID>()
    @State private var busy=false
    @State private var message:String?
    private var notes:[ReviewNote] {session.document?.reviewNotes ?? []}
    var body:some View {
        VStack(alignment:.leading,spacing:12) {
            Text(L10n.text("Las notas se guardan dentro de .nab. Se anclan al párrafo u objeto seleccionado; si se elimina, la nota indica que perdió su destino.")).font(.callout).foregroundStyle(.secondary)
            HStack {Text(editingID == nil ? L10n.text("Nueva nota para la selección") : L10n.text("Editar nota")).font(.headline);Spacer();if editingID != nil {Button(L10n.text("Cancelar edición")){editingID=nil;text=""}}}
            TextEditor(text:$text).font(.body).frame(height:70).overlay{Rectangle().stroke(Color(nsColor:.separatorColor),lineWidth:0.5)}
            HStack {Text(L10n.format("%@ / 8000 caracteres",text.count)).font(.caption).foregroundStyle(.secondary);Spacer();Button(L10n.text("Guardar nota")){save()}.disabled(text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || text.count>8000 || (editingID==nil && session.selectedBlock==nil && session.selectedNode==nil))}
            if notes.isEmpty {ContentUnavailableView(L10n.text("Sin notas de revisión"),systemImage:"text.bubble")} else {
                List(notes){note in noteRow(note)}
            }
            if let message {Text(message).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)}
            HStack {Text(L10n.text("Exporta las notas marcadas sobre una copia del PDF vigente. Los objetos se localizan en su párrafo contenedor.")).font(.caption).foregroundStyle(.secondary);Spacer();if busy {ProgressView().controlSize(.small)};Button(L10n.text("PDF con notas…")){exportPDF()}.disabled(selected.isEmpty || !session.canSynchronize || busy)}
            if !session.canSynchronize {Text(L10n.text("Compón o actualiza el PDF con LaTeX para habilitar la exportación de notas.")).font(.caption).foregroundStyle(.secondary)}
        }.padding(22).onChange(of:session.document?.id){_,_ in text="";editingID=nil;selected=[];message=nil}
    }
    private func noteRow(_ note:ReviewNote)->some View {
        HStack(alignment:.top,spacing:12) {
            Toggle(L10n.text("Incluir"),isOn:Binding(get:{selected.contains(note.id)},set:{if $0{selected.insert(note.id)}else{selected.remove(note.id)}})).labelsHidden().help(L10n.text("Incluir en el PDF con notas"))
            VStack(alignment:.leading,spacing:5){Text(note.text).lineLimit(3);Text(note.resolved ? L10n.text("Resuelta") : L10n.text("Pendiente")).font(.caption).foregroundStyle(.secondary);if let d=session.document,let id=note.blockID(in:d){Button(L10n.text("Mostrar párrafo")){session.reveal(blockID:id,highlight:true);session.sheet=nil}.font(.caption)} else {Text(L10n.text("Destino eliminado")).font(.caption).foregroundStyle(.secondary)}}
            Spacer()
            Menu {Button(L10n.text("Editar nota")){editingID=note.id;text=note.text};Button(note.resolved ? L10n.text("Marcar pendiente") : L10n.text("Resolver")){session.mutate(L10n.text("Cambiar estado de nota")){d in if let i=d.reviewNotes?.firstIndex(where:{$0.id==note.id}){d.reviewNotes?[i].resolved.toggle()}}};Button(L10n.text("Eliminar nota"),role:.destructive){session.mutate(L10n.text("Eliminar nota")){$0.reviewNotes?.removeAll{$0.id==note.id}};selected.remove(note.id);if editingID==note.id{editingID=nil;text=""}}}label:{Image(systemName:"ellipsis")}
        }.padding(.vertical,5)
    }
    private func save(){let value=text.trimmingCharacters(in:.whitespacesAndNewlines);session.mutate(L10n.text("Guardar nota de revisión")){d in
        if let editingID,let i=d.reviewNotes?.firstIndex(where:{$0.id==editingID}){d.reviewNotes?[i].text=value}
        else if let id=session.selectedNode {d.reviewNotes=(d.reviewNotes ?? [])+[ReviewNote(anchor:.node,targetID:id,text:value)]}
        else if let id=session.selectedBlock {d.reviewNotes=(d.reviewNotes ?? [])+[ReviewNote(anchor:.block,targetID:id,text:value)]}
    };editingID=nil;text=""}
    private func exportPDF(){guard session.canSynchronize,let d=session.document,let map=session.compilation?.synchronization else{return};let version=session.editVersion,wanted=notes.filter{selected.contains($0.id)}
        let panel=NSSavePanel();panel.allowedContentTypes=[.pdf];panel.nameFieldStringValue="Revision.pdf";guard panel.runModal() == .OK,let destination=panel.url else{return}
        guard destination.standardizedFileURL != map.pdf.standardizedFileURL else{session.error=L10n.text("Elige otro destino para conservar el PDF original.");return}
        busy=true;message=nil
        Task {defer{busy=false};do {
            var placements:[ReviewPDFExport.Placement]=[]
            for note in wanted {
                guard let block=note.blockID(in:d) else{throw NabError.invalid(L10n.text("Una nota marcada perdió su destino. Desmárcala para continuar."))}
                let locations=try await map.locations(for:block)
                guard let location=locations.first else{throw NabError.invalid(L10n.text("No se encontró una ubicación comprobada para una nota. Desmárcala o vuelve a componer."))}
                placements.append(.init(note:note,location:location))
            }
            let data=try await ReviewPDFExport.data(pdf:map.pdf,placements:placements)
            guard session.document?.id==d.id,session.editVersion==version,session.canSynchronize else{throw NabError.invalid(L10n.text("El documento cambió. Actualiza el PDF antes de exportar las notas."))}
            try await WritingToolDisk.write(data,to:destination);message=L10n.text("Copia PDF con notas guardada.");NSWorkspace.shared.activateFileViewerSelecting([destination])
        }catch{session.error=error.localizedDescription}}
    }
}

struct PortableExportView:View {
    let session:Session
    let editorial:Bool
    @State private var prepared:EditorialExport?
    @State private var markdown:MarkdownExport?
    @State private var document:NabDocument?
    @State private var version = -1
    @State private var busy=false
    @State private var message:String?
    @State private var operation:Task<Void,Never>?
    init(session:Session,editorial:Bool,prepared:EditorialExport?=nil,markdown:MarkdownExport?=nil) {
        self.session=session;self.editorial=editorial
        _prepared=State(initialValue:prepared);_markdown=State(initialValue:markdown)
        _document=State(initialValue:(prepared != nil || markdown != nil) ? session.document : nil)
        _version=State(initialValue:(prepared != nil || markdown != nil) ? session.editVersion : -1)
    }
    var body:some View {
        VStack(alignment:.leading,spacing:16) {
            Text(editorial ? L10n.text("Prepara una copia del proyecto LaTeX con los recursos de la plantilla. Revisa el inventario y las licencias antes de crear el ZIP.") : L10n.text("Exporta texto, tablas, fórmulas y recursos con rutas relativas. Revisa las diferencias antes de continuar.")).foregroundStyle(.secondary)
            HStack {Button(L10n.text("Preparar exportación")){prepare()}.disabled(busy || session.document==nil);if busy {ProgressView().controlSize(.small)};Spacer();Button(editorial ? L10n.text("Guardar ZIP…") : L10n.text("Guardar carpeta Markdown…")){save()}.buttonStyle(.borderedProminent).disabled(busy || version != session.editVersion || document?.id != session.document?.id || (prepared==nil && markdown==nil))}
            if let message {Text(message).font(.callout).foregroundStyle(.secondary)}
            ScrollView {VStack(alignment:.leading,spacing:14){
                if let prepared {Text(L10n.text("Archivo de entrada: ")+prepared.main).font(.headline).textSelection(.enabled);ForEach(prepared.warnings,id:\.self){Text($0).font(.callout)};DisclosureGroup(L10n.format("Licencias identificadas: %@",prepared.licenses.count)){if prepared.licenses.isEmpty {Text(L10n.text("No se identificó un archivo de licencia. Revisa los derechos del paquete original."))};ForEach(prepared.licenses,id:\.self){Text($0).textSelection(.enabled)}};Divider();ForEach(prepared.files,id:\.path){file in HStack{Text(file.path).textSelection(.enabled);Spacer();Text(ByteCountFormatter.string(fromByteCount:Int64(file.bytes),countStyle:.file)).foregroundStyle(.secondary)}.font(.caption)}}
                if let markdown {ForEach(markdown.warnings,id:\.self){Text($0).font(.callout)};DisclosureGroup(L10n.text("Vista del Markdown")){Text(markdown.text).font(.system(.caption,design:.monospaced)).textSelection(.enabled)};Text(L10n.format("Recursos relativos: %@",markdown.resources.count)).font(.caption)}
            }.frame(maxWidth:.infinity,alignment:.leading)}
            if version>=0 && (version != session.editVersion || document?.id != session.document?.id) {Text(L10n.text("El documento cambió. Prepara de nuevo la exportación.")).font(.caption).foregroundStyle(.secondary)}
        }.padding(22).onDisappear{operation?.cancel();if let prepared {Task{await prepared.discard()}}}
    }
    private func prepare(){guard let d=session.document else{return};let revision=session.editVersion;busy=true;message=nil
        operation=Task {defer{busy=false};if let prepared{await prepared.discard()};prepared=nil;markdown=nil
            do {if editorial{let result=try await EditorialExport.prepare(d);if Task.isCancelled{await result.discard();return};prepared=result}else{let result=try await WritingToolDisk.markdownPreview(d);try Task.checkCancellation();markdown=result};document=d;version=revision}
            catch is CancellationError {} catch{session.error=error.localizedDescription}
        }
    }
    private func save(){guard let d=document,version==session.editVersion,d.id==session.document?.id else{return}
        let destination:URL
        if editorial {let p=NSSavePanel();p.nameFieldStringValue="Naberius-editorial.zip";guard p.runModal() == .OK,let url=p.url else{return};destination=url}
        else {let p=NSOpenPanel();p.canChooseDirectories=true;p.canChooseFiles=false;p.canCreateDirectories=true;guard p.runModal() == .OK,let root=p.url else{return};destination=root.appendingPathComponent("Naberius-Markdown-"+UUID().uuidString.prefix(8))}
        busy=true;operation=Task{defer{busy=false};do {try Task.checkCancellation();if let prepared {try await prepared.archive(to:destination)}else{try await WritingToolDisk.markdown(d,to:destination)};message=L10n.text("Exportación guardada.");NSWorkspace.shared.activateFileViewerSelecting([destination])}catch is CancellationError {} catch{session.error=error.localizedDescription}}
    }
}

struct CitationCard:View {
    let session:Session
    @State private var editing:Reference?
    @State private var editingDocumentID:UUID?
    private var citation:AcademicNode? {session.document?.nodes.first{$0.id==session.selectedNode && $0.kind == .citation}}
    var body:some View {
        VStack(alignment:.leading,spacing:14) {
            Text(L10n.text("Ficha de cita")).font(.headline)
            if let citation {
                if !citation.locator.isEmpty {Text(L10n.text("Localizador: ")+citation.locator).font(.caption).foregroundStyle(.secondary)}
                ScrollView {VStack(alignment:.leading,spacing:16){ForEach(citation.referenceIDs,id:\.self){id in
                    if let ref=session.document?.references.first(where:{$0.id==id}) {VStack(alignment:.leading,spacing:5){Text(ref.title).font(.headline);Text(ref.authors);Text([ref.year,ref.container].filter{!$0.isEmpty}.joined(separator:" · ")).foregroundStyle(.secondary);Button(L10n.text("Editar registro…")){editingDocumentID=session.document?.id;editing=ref}}
                    } else {Text(L10n.text("Referencia no encontrada")).foregroundStyle(.secondary)}
                }}}
                Button(L10n.text("Editar cita y localizador…")){session.showCitationCard=false;session.sheet = .citation}
            } else {Text(L10n.text("Selecciona una cita en el documento para ver sus registros.")).foregroundStyle(.secondary)}
        }.padding(18).frame(width:360,height:citation==nil ? 150 : 330)
        .sheet(item:$editing){reference in ReferenceForm(reference:reference){updated in guard session.document?.id==editingDocumentID else{editing=nil;return};session.mutate(L10n.text("Editar referencia")){d in if let i=d.references.firstIndex(where:{$0.id==updated.id}){d.references[i]=updated}};session.refreshCitations();editing=nil}}
    }
}
