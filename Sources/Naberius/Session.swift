import SwiftUI
import Observation
import PDFKit
import NaberiusCore
import UniformTypeIdentifiers

struct Recent: Codable, Identifiable {
    var path: String
    var opened: Date
    var title: String
    var id: String { path }
}
@Observable final class Session {
    var document: NabDocument?
    var currentURL: URL?
    var status = L10n.text("Todo en tu Mac")
    var error: String?
    var recent: [Recent] = []
    var library: [Reference] = []
    var libraryPersonal=false
    var bibliographyImport:BibliographyImportReport?
    private var importPersonal=false
    var templates = DocumentTemplate.builtins
    var pageMode = true
    var zoom=1.0
    var focusMode = false
    var typewriterMode=false
    var selectionText=""
    var writingMetrics=WritingMetrics("")
    private var metricsTask:Task<Void,Never>?
    var showCounts=false
    var showCitationCard=false
    var inspector = false
    var showFind = false
    var sheet: Sheet?
    var citations = CitationOutput()
    var previewURL: URL?
    var editorMode:EditorMode = .writing
    var showProof:Bool {
        get {editorMode == .pdf}
        set {setEditorMode(newValue ? .pdf : .writing,persist:false)}
    }
    var automaticPreview=true
    var previewDelay=4.0
    var previewIssue:String?
    var previewActive=true
    private var automaticTask:Task<Void,Never>?
    private var failedPreviewVersion:Int?
    private var compileToken=UUID()
    private var automaticCompilation=false
    private let compilationService:any DocumentCompiling
    private let preferences:UserDefaults
    let mathPalette:MathPaletteState
    var compilation: Compilation?
    var failedComposition:CompositionFailure?
    var preparingResources=false
    var resourceMessage:String?
    var canPrepareResources:Bool {document != nil && failedComposition?.canPrepareResources==true}
    private var failedEquationID:UUID?
    func showResourcePreparation() {
        error=nil
        sheet = .resources
    }
    func prepareLaTeXResources() {
        guard document != nil,!compiling else{return}
        error=nil
        compile(allowNetwork:true,presentProof:false)
    }
    var pdfNavigation:PDFNavigationRequest?
    var synchronizationMessage:String?
    var synchronizing=false
    private var navigationToken=UUID()
    private var navigationTask:Task<Void,Never>?
    private let navigationService:any PDFNavigating
    var canSynchronize:Bool {compilation?.synchronization?.documentID==document?.id && compilation?.synchronization != nil && compilation?.synchronization?.pdf==previewURL && !proofNeedsUpdate && !compiling}

    var proofZoom:Double?
    var proofPage = 0
    var proofPageCount = 0
    var equationImages: [MathExpression:NSImage] = [:]
    var renderingEquation = false
    private var previewVersion = -1
    var proofNeedsUpdate: Bool { previewURL == nil || previewVersion != editVersion }
    private var equationTask: Task<Void,Never>?
    var compiling = false
    var selectedStyle: BlockStyle = .paragraph
    var selectedNode: UUID?
    var inlineTableID:UUID?
    var selectedBlock: UUID?
    var revision = 0
    var recoveryFiles: [URL] = []
    var findQuery = ""
    var replaceQuery = ""
    var caseSensitive = false
    var wholeWord = false
    var matchCount = 0
    var matchPosition = 0
    var editor: NativeTextView?
    let undo = UndoManager()
    private let disk = DocumentDisk()
    private let filePanelFilter=NabFilePanelFilter()
    private var openFilePanel:NSOpenPanel?
    private var expected: Data?
    private var documentOperation=UUID()
    private var autosave: Task<Void,Never>?
    private var citationTask: Task<Void,Never>?
    private var citationRequest=UUID()
    private var compileTask: Task<Void,Never>?
    private var retainedProofs:[Compilation]=[]
    private var journalTask:Task<Void,Error>?
    private struct PendingRecovery {
        let request: UUID
        let snapshot: NabDocument
        var failure: Error?
    }
    private var pendingRecovery: [UUID: PendingRecovery] = [:]
    private(set) var editVersion = 0
    var showReview=false
    var review:DocumentReview?
    var compositionReview:CompositionReview?
    var reviewReference:ReviewReferenceRequest?
    var reviewing=false
    var reviewTask:Task<Void,Never>?
    private var lastTypingTime=Date.distantPast
    private var lastTypingBlock:UUID?
    private var lastTypingEnd=0
    var restoreSelection=false
    private var saving = false
    let support: URL
    enum Sheet: String, Identifiable { case templates, library, insert, citation, link, reference, about, export, recovery, diagnostic, abstractEditor, resources, history, notes, markdown, editorial; var id: String { rawValue } }
    init(supportDirectory:URL? = nil,compilationService:(any DocumentCompiling)? = nil,preferences:UserDefaults? = nil,navigationService:(any PDFNavigating)?=nil) {
        self.compilationService=compilationService ?? SystemDocumentCompiler()
        self.navigationService=navigationService ?? SystemPDFNavigator()
        let chosenPreferences=preferences ?? UserDefaults.standard
        self.preferences=chosenPreferences
        self.mathPalette=MathPaletteState(preferences:chosenPreferences)
        typewriterMode=self.preferences.bool(forKey:"typewriterMode")
        automaticPreview=self.preferences.object(forKey:"automaticPreview") as? Bool ?? true
        previewDelay=self.preferences.object(forKey:"previewDelay") as? Double ?? 4.0
        support = supportDirectory ?? FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("Naberius")
        try? FileManager.default.createDirectory(at:support,withIntermediateDirectories:true)
        recent = (try? JSONDecoder().decode([Recent].self,from:Data(contentsOf:support.appendingPathComponent("recent.json")))) ?? []
        library = (try? JSONDecoder().decode([Reference].self,from:Data(contentsOf:support.appendingPathComponent("library.json")))) ?? []
        if let personal = try? JSONDecoder().decode([DocumentTemplate].self,from:Data(contentsOf:support.appendingPathComponent("templates.json"))) { templates += personal }
        recoveryFiles = (try? FileManager.default.contentsOfDirectory(at:support.appendingPathComponent("Recovery"),includingPropertiesForKeys:nil).filter{$0.pathExtension=="nab"}) ?? []
        undo.levelsOfUndo=100
        if CommandLine.arguments.contains("--demo") { new(example:true) }
        else if UserDefaults.standard.bool(forKey:"reopenLast"),let last=recent.first,FileManager.default.fileExists(atPath:last.path){open(URL(fileURLWithPath:last.path))}
    }
    func new(template: DocumentTemplate? = nil, example: Bool = false) {
        beginDocumentChange()
        let chosen = template
            ?? templates.first { $0.id == preferences.string(forKey: "defaultTemplateID") }
            ?? DocumentTemplate.builtins[0]
        var draft: NabDocument
        if let package = chosen.package {
            draft = NabDocument(template: chosen)
            draft.metadata = package.initialMetadata()
            let heading = package.plan.firstHeading.isEmpty ? L10n.text("Introducción") : package.plan.firstHeading
            draft.blocks = [Block(draft.metadata.title, style: .title), Block(heading, style: .heading1), Block()]
            draft.cursor = Cursor(location: draft.blocks.map(\.text).joined(separator: "\n").utf16.count)
        } else if example {
            draft = .example
            if let template { draft.template = template }
        } else {
            draft = NabDocument(template: chosen)
        }
        installDocument(draft)
        queueJournal(draft)
        changed()
        restorePreferredEditorMode()
    }

    @discardableResult private func beginDocumentChange() -> UUID {
        editor?.finishEquationEditing()
        editor?.finishTableEditing()
        flushRecovery()
        documentOperation = UUID()
        cancelCompile()
        cancelCitations()
        return documentOperation
    }

    private func installDocument(_ snapshot: NabDocument, url: URL? = nil, fingerprint: Data? = nil) {
        resetReview()
        discardProofs()
        previewURL = nil
        compilation = nil
        previewIssue = nil
        failedComposition = nil
        failedPreviewVersion = nil
        showProof = false
        proofPage = 0
        proofPageCount = 0
        document = snapshot
        currentURL = url
        expected = fingerprint
        selectedNode = nil
        selectedBlock = nil
        selectedStyle = .paragraph
        selectionText = ""
        writingMetrics = WritingMetrics("")
        showCitationCard = false
        undo.removeAllActions()
        revision += 1
        refreshCitations()
    }

    @discardableResult func installTemplate(_ template:DocumentTemplate)->String {
        if let package=template.package,let existing=templates.first(where:{$0.package?.files==package.files}) {return existing.id}
        templates.append(template);persistLocal();return template.id
    }
    func reveal(blockID:UUID,highlight:Bool=false) {
        if showProof {showProof=false}
        guard let editor else{return}
        editor.attributedString().enumerateAttribute(NSAttributedString.Key("nab.block"),in:NSRange(location:0,length:editor.string.utf16.count)){value,range,stop in
            if value as? String == blockID.uuidString {self.selectedBlock=blockID;editor.revealRange(NSRange(location:range.location,length:highlight ? range.length : 0));stop.pointee=true}
        }
    }
    func goHome() {
        beginDocumentChange()
        resetReview()
        document = nil
        metricsTask?.cancel()
        writingMetrics = WritingMetrics("")
        selectionText = ""
        discardProofs()
    }
    func openPanel() {
        guard openFilePanel == nil else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.data]
        panel.allowsOtherFileTypes = true
        panel.delegate = filePanelFilter
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        openFilePanel = panel
        let completion: (NSApplication.ModalResponse) -> Void = { [weak self, weak panel] response in
            let url = response == .OK ? panel?.url : nil
            self?.openFilePanel = nil
            if let url { self?.open(url) }
        }
        if let window = NSApp.keyWindow {
            panel.beginSheetModal(for: window, completionHandler: completion)
        } else {
            panel.begin(completionHandler: completion)
        }
    }
    func open(_ url: URL, recovered: Bool = false) {
        let operation = beginDocumentChange()
        Task {
            do {
                let (stored, fingerprint) = try await disk.read(url)
                let snapshot = recovered ? try await disk.readRecovery(url) : stored
                guard documentOperation == operation else { return }
                installDocument(snapshot, url: recovered ? nil : url, fingerprint: recovered ? nil : fingerprint)
                status = recovered ? L10n.text("Version recuperada · guarda una copia") : "Guardado"
                editVersion += 1
                cancelNavigation()
                scheduleMetrics()
                if !recovered { recordRecent(url, title: snapshot.metadata.title) }
                restorePreferredEditorMode()
            } catch {
                guard documentOperation == operation else { return }
                self.error = error.localizedDescription
            }
        }
    }
    func mutate(_ title: String = L10n.text("Editar documento"), registerUndo:Bool = true, _ body: (inout NabDocument)->Void) {
        guard var d = document else { return }; let old = d; body(&d)
        if d.template.package != nil {
            d.schemaVersion=max(d.schemaVersion,d.minimumSchemaVersion)
            for (key,style) in [(\Metadata.title,BlockStyle.title),(\Metadata.subtitle,BlockStyle.subtitle)] {
                if d.metadata[keyPath:key] != old.metadata[keyPath:key],let index=d.blocks.firstIndex(where:{$0.style==style}) {
                    d.blocks[index].runs=[TextRun(d.metadata[keyPath:key])]
                } else if let block=d.blocks.first(where:{$0.style==style}) {d.metadata[keyPath:key]=block.text}
            }
        }
        guard d != old else { return }
        if registerUndo{undo.registerUndo(withTarget:self) { target in target.restore(old,title:title) }; undo.setActionName(title)}
        if title != "Escribir"{lastTypingBlock=nil}
        d.schemaVersion=max(d.schemaVersion,d.minimumSchemaVersion)
        d.modified = Date(); document = d; revision += 1; queueJournal(d); changed()
    }
    func restore(_ d: NabDocument, title: String) {
        if let current = document { undo.registerUndo(withTarget:self) { $0.restore(current,title:title) } }
        restoreSelection=true;lastTypingBlock=nil
        var restored=d;restored.modified=Date();document = restored; revision += 1; undo.setActionName(title);queueJournal(restored); changed(); refreshCitations()
    }
    func textChanged(_ blocks: [Block], cursor: Cursor) {
        let previous=document?.blocks ?? [],lookup=Dictionary(uniqueKeysWithValues:previous.map{($0.id,$0)})
        let changed=blocks.filter{lookup[$0.id] != $0}
        let blockID=changed.count==1 ? changed.first?.id : nil
        let coalesce=blockID != nil && blockID==lastTypingBlock && Date().timeIntervalSince(lastTypingTime)<0.8 && abs(cursor.location-lastTypingEnd)<=2 && document?.cursor.length==0
        mutate("Escribir",registerUndo:!coalesce) { $0.blocks = blocks; $0.cursor = cursor }
        lastTypingBlock=blockID;lastTypingTime=Date();lastTypingEnd=cursor.location
    }
    func changed() {
        cancelNavigation()
        resourceMessage=nil
        editVersion += 1;scheduleMetrics(); status = currentURL == nil ? L10n.text("Sin guardar · recuperación local") : L10n.text("Cambios sin guardar")
        if automaticCompilation {cancelCompile()}
        scheduleAutomaticPreview()
        autosave?.cancel(); let id = document?.id
        autosave = Task { do { try await Task.sleep(for:.seconds(2)); guard document?.id == id else { return }; await persist(forcePanel:false) } catch {} }
    }
    private func scheduleMetrics() {
        metricsTask?.cancel()
        guard let snapshot=document else{writingMetrics=WritingMetrics("");return}
        let version=editVersion
        metricsTask=Task {do {try await Task.sleep(for:.milliseconds(300));let result=await Self.count(snapshot);guard !Task.isCancelled,document?.id==snapshot.id,editVersion==version else{return};writingMetrics=result}catch{}}
    }
    @concurrent private static func count(_ snapshot:NabDocument)async->WritingMetrics {WritingMetrics(snapshot.blocks.map(\.text).joined(separator:"\n"))}
    func waitForMetricsForTesting()async {await metricsTask?.value}
    private func queueJournal(_ snapshot: NabDocument) {
        enqueueRecovery(snapshot, consolidate: false)
    }

    private func enqueueRecovery(_ snapshot: NabDocument, consolidate: Bool) {
        let previous = journalTask
        let directory = support.appendingPathComponent("Recovery")
        let request = UUID()
        pendingRecovery[snapshot.id] = PendingRecovery(request: request, snapshot: snapshot)
        journalTask = Task {
            // A later full snapshot can recover after an earlier disk failure.
            _ = try? await previous?.value
            do {
                if consolidate { try await disk.recovery(snapshot, directory: directory) }
                else { try await disk.journal(snapshot, directory: directory) }
                if pendingRecovery[snapshot.id]?.request == request {
                    pendingRecovery.removeValue(forKey: snapshot.id)
                }
            } catch {
                if pendingRecovery[snapshot.id]?.request == request {
                    pendingRecovery[snapshot.id]?.failure = error
                    self.error = L10n.text("No se pudo persistir el diario de recuperación: ") + error.localizedDescription
                }
                throw error
            }
        }
    }

    func flushRecovery() {
        autosave?.cancel()
        guard let snapshot = document else { return }
        enqueueRecovery(snapshot, consolidate: true)
    }

    func finishRecovery() async throws {
        autosave?.cancel()
        try await completeRecovery()
    }

    private func completeRecovery() async throws {
        _ = try? await journalTask?.value
        // Failed snapshots stay available after Home and can be retried after storage is repaired.
        let retries = pendingRecovery.values.map(\.snapshot).filter { $0.id != document?.id }
        for snapshot in retries { enqueueRecovery(snapshot, consolidate: true) }
        if let snapshot = document { enqueueRecovery(snapshot, consolidate: true) }
        try await journalTask?.value
        if let failure = pendingRecovery.values.compactMap(\.failure).first { throw failure }
    }
    func save(copy: Bool = false) { Task { await persist(forcePanel:true,copy:copy) } }
    func persist(forcePanel: Bool, copy: Bool = false) async {
        guard !saving, let d = document else { return }
        var target = copy ? nil : currentURL
        if target == nil && forcePanel {
            let panel = NSSavePanel(); panel.allowedContentTypes = [UTType(filenameExtension:"nab") ?? .data]; panel.nameFieldStringValue = d.metadata.title+".nab"
            guard panel.runModal() == .OK else { return }; target = panel.url
        }
        let version=editVersion
        saving = true; defer { saving = false;if version != editVersion && document?.id==d.id{Task{await self.persist(forcePanel:false)}} }
        status = "Guardando…"
        do {
            try await completeRecovery()
            if let target {
                let hash = try await disk.save(d,to:target,expected:target == currentURL ? expected : nil)
                guard document?.id == d.id else { return }
                currentURL = target; expected = hash; recordRecent(target,title:d.metadata.title)
            }
            status = version == editVersion ? (target == nil ? L10n.text("Recuperación local guardada") : "Guardado") : L10n.text("Cambios sin guardar")
        } catch { self.error = error.localizedDescription; status = L10n.text("No se pudo guardar · contenido conservado") }
    }
    func recordRecent(_ url: URL, title: String) {
        recent.removeAll{$0.path==url.path}; recent.insert(Recent(path:url.path,opened:Date(),title:title),at:0); recent = Array(recent.prefix(20)); persistLocal()
    }
    func persistLocal() {
        do {
            try JSONEncoder().encode(recent).write(to:support.appendingPathComponent("recent.json"),options:.atomic)
            try JSONEncoder().encode(library).write(to:support.appendingPathComponent("library.json"),options:.atomic)
            try JSONEncoder().encode(templates.filter{$0.category != "Integradas"}).write(to:support.appendingPathComponent("templates.json"),options:.atomic)
        } catch { self.error = L10n.text("No se pudo guardar la biblioteca o configuración local: ")+error.localizedDescription }
    }
    private func cancelCitations() {
        citationRequest = UUID()
        citationTask?.cancel()
    }

    @discardableResult func refreshCitations() -> Task<Void, Never>? {
        cancelCitations()
        guard let snapshot = document else { return nil }
        let request = citationRequest
        let task = Task {
            do {
                try await Task.sleep(for: .milliseconds(250))
                let output = try await Self.citationsFor(snapshot)
                guard !Task.isCancelled, citationRequest == request, document?.id == snapshot.id else { return }
                citations = output
                revision += 1
            } catch is CancellationError {
                // Superseded citation work is normal while editing.
            } catch {
                guard !Task.isCancelled, citationRequest == request, document?.id == snapshot.id else { return }
                self.error = error.localizedDescription
            }
        }
        citationTask = task
        return task
    }
    @concurrent static func citationsFor(_ d: NabDocument) async throws -> CitationOutput { try Bibliography.render(d) }
    func insert(_ input: AcademicNode) {
        guard !showProof else{return}
        var node=input;node.normalizeTableIdentity()
        mutate(L10n.text("Insertar elemento")) { $0.nodes.append(node) }
        editor?.insertNode(node); selectedNode = node.id; inspector = true; refreshCitations()
    }
    func pasteImage(_ image:NSImage) {
        guard let tiff=image.tiffRepresentation,let rep=NSBitmapImageRep(data:tiff),let png=rep.representation(using:.png,properties:[:]),png.count<=32*1024*1024 else{error=L10n.text("La imagen del portapapeles no pudo convertirse.");return}
        let a=Asset(name:L10n.text("Imagen pegada.png"),mediaType:"image/png",data:png)
        mutate(L10n.text("Pegar imagen")){$0.assets.append(a)};var n=AcademicNode(.figure);n.assetID=a.id;n.caption=L10n.text("Imagen pegada");insert(n)
    }
    func importFigure() {
        let p = NSOpenPanel(); p.allowedContentTypes = [.png,.jpeg,.tiff,.pdf]; guard p.runModal() == .OK, let url = p.url else { return }
        do { try addFigure(url) } catch { self.error = error.localizedDescription }
    }
    func addFigure(_ url: URL) throws {
        let data = try Data(contentsOf:url); guard data.count <= 32*1024*1024, let image = NSImage(data:data), image.size.width <= 24000, image.size.height <= 24000 else { throw NabError.invalid(L10n.text("La imagen no es válida o supera el tamaño admitido.")) }
        let ext = url.pathExtension.lowercased(); let media = ext == "pdf" ? "application/pdf" : (["jpg","jpeg"].contains(ext) ? "image/jpeg" : "image/png")
        var encoded = data
        if ext == "tiff", let rep = NSBitmapImageRep(data:data), let png = rep.representation(using:.png,properties:[:]) { encoded = png }
        var asset = Asset(name:url.lastPathComponent,mediaType:media,data:encoded);if ext=="tiff"{asset.originalData=data}
        mutate(L10n.text("Añadir imagen")) { $0.assets.append(asset) }
        var n = AcademicNode(.figure); n.assetID = asset.id; n.caption = url.deletingPathExtension().lastPathComponent; insert(n)
    }
    func importReferences(personal:Bool=false) {
        let panel=NSOpenPanel();panel.allowedContentTypes=[.json,.plainText];panel.allowsOtherFileTypes=true;panel.canChooseDirectories=false
        let completion:(NSApplication.ModalResponse)->Void = { [weak self] response in
            guard response == .OK,let url=panel.url,let self else{return}
            let targetID=self.document?.id
            Task {
                do {
                    var report=try await Self.analyzeBibliography(url)
                    report.sourceName=url.lastPathComponent
                    guard personal || self.document?.id==targetID else{self.error=L10n.text("El documento cambió durante el análisis. Vuelve a importar el archivo.");return}
                    self.bibliographyImport=report;self.importPersonal=personal;self.libraryPersonal=personal;self.sheet = .library
                } catch {self.error=error.localizedDescription}
            }
        }
        if let window=NSApp.keyWindow {panel.beginSheetModal(for:window,completionHandler:completion)}
        else {panel.begin(completionHandler:completion)}
    }
    @concurrent private static func analyzeBibliography(_ url:URL)async throws->BibliographyImportReport {
        let size=try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
        guard size<=10*1024*1024 else{throw NabError.invalid(L10n.text("La bibliografía supera 10 MB."))}
        return try BibliographyImporter.read(Data(contentsOf:url),fileExtension:url.pathExtension)
    }
    func acceptBibliography(_ ids:Set<UUID>) {
        guard let report=bibliographyImport else{return}
        let references=report.references.filter{ids.contains($0.id)}
        if importPersonal {library += references;persistLocal()}
        else {mutate(L10n.text("Importar bibliografía")){$0.references += references};refreshCitations()}
        libraryPersonal=importPersonal;bibliographyImport=nil;sheet = .library
    }
    private func restorePreferredEditorMode() {
        setEditorMode(EditorMode(rawValue:preferences.string(forKey:"preferredEditorMode") ?? "writing") ?? .writing,persist:false)
    }
    func setEditorMode(_ mode:EditorMode,persist:Bool=true) {
        if mode == .pdf {editor?.finishEquationEditing();editor?.finishTableEditing()}
        editorMode=mode
        if persist {preferences.set(mode.rawValue,forKey:"preferredEditorMode")}
        automaticTask?.cancel()
        if mode == .combined {
            inspector=false
            if previewURL==nil || proofNeedsUpdate {scheduleAutomaticPreview()}
        } else if automaticCompilation {cancelCompile()}
    }
    func setPreviewDelay(_ delay:Double) {
        previewDelay=min(30,max(2,delay));preferences.set(previewDelay,forKey:"previewDelay");scheduleAutomaticPreview()
    }
    func setAutomaticPreview(_ enabled:Bool) {
        automaticPreview=enabled;preferences.set(enabled,forKey:"automaticPreview")
        automaticTask?.cancel()
        if enabled {failedPreviewVersion=nil;scheduleAutomaticPreview()}
        else if automaticCompilation {cancelCompile()}
    }
    func setPreviewActive(_ active:Bool) {
        previewActive=active;automaticTask?.cancel()
        if active {scheduleAutomaticPreview()}
        else if automaticCompilation {cancelCompile()}
    }
    private func scheduleAutomaticPreview() {
        automaticTask?.cancel()
        guard editorMode == .combined,automaticPreview,previewActive,document != nil,proofNeedsUpdate,failedPreviewVersion != editVersion else{return}
        let version=editVersion,id=document?.id,delay=max(0.02,previewDelay)
        automaticTask=Task {
            do {
                try await Task.sleep(for:.seconds(delay))
                guard !Task.isCancelled,editorMode == .combined,automaticPreview,previewActive,document?.id==id,editVersion==version,!compiling else{return}
                compile(presentProof:false,automatic:true)
            } catch {}
        }
    }
    func openProof() {
        editor?.finishEquationEditing();editor?.finishTableEditing();setEditorMode(.pdf)
        if previewURL == nil && !compiling {compile()}
    }
    func compile(allowNetwork:Bool=false,presentProof:Bool=true,automatic:Bool=false) {
        if !automatic {editor?.finishEquationEditing();editor?.finishTableEditing()}
        guard let d=document,!compiling else{return}
        if presentProof && editorMode != .combined {setEditorMode(.pdf,persist:false)}
        guard let engine=compilationService.engine() else {
            failedComposition=nil
            recordCompositionReview(document:d,version:editVersion,findings:[],log:"",failure:NabError.missingEngine.localizedDescription)
            if automatic {previewIssue=NabError.missingEngine.localizedDescription;failedPreviewVersion=editVersion}
            else {error=NabError.missingEngine.localizedDescription}
            return
        }
        automaticTask?.cancel()
        let version=editVersion,token=UUID();compileToken=token
        compiling=true;automaticCompilation=automatic;previewIssue=nil
        preparingResources=allowNetwork
        if allowNetwork {resourceMessage=L10n.text("Preparando recursos de LaTeX…")}
        compileTask=Task {
            defer {
                if compileToken==token {
                    compiling=false;automaticCompilation=false;preparingResources=false
                    if editorMode == .combined,proofNeedsUpdate,failedPreviewVersion != editVersion {scheduleAutomaticPreview()}
                }
            }
            do {
                if allowNetwork {
                    try await compilationService.prepareResources(d,engine)
                    try Task.checkCancellation()
                    guard compileToken==token,document?.id==d.id else{return}
                    resourceMessage=L10n.text("Verificando el PDF sin conexión…")
                }
                let result=try await compilationService.run(d,engine,false)
                guard compileToken==token,document?.id==d.id,!Task.isCancelled else{await Composer.discard(result);return}
                retainedProofs.append(result)
                if retainedProofs.count>2 {let expired=retainedProofs.removeFirst();Task {await Composer.discard(expired)}}
                cancelNavigation()
                recordCompositionReview(document:d,version:version,findings:result.diagnostics,log:result.log)
                previewURL=result.pdf;compilation=result;failedComposition=nil;previewVersion=version;failedPreviewVersion=nil;previewIssue=nil
                proofPageCount=PDFDocument(url:result.pdf)?.pageCount ?? 0
                proofPage=min(proofPage,max(0,proofPageCount-1))
                if allowNetwork {
                    resourceMessage=L10n.text("Recursos preparados. PDF verificado sin conexión.")
                    if let id=failedEquationID {failedEquationID=nil;renderEquation(id)}
                }
            } catch {
                if compileToken==token,!Task.isCancelled {
                    failedComposition=error as? CompositionFailure;failedPreviewVersion=version
                    recordCompositionReview(document:d,version:version,findings:failedComposition?.diagnostics ?? [],log:failedComposition?.log ?? "",failure:error.localizedDescription)
                    if allowNetwork {resourceMessage=L10n.text("La preparación no terminó. Puedes volver a intentarlo.")}
                    previewIssue=error.localizedDescription
                    if !automatic {self.error=error.localizedDescription}
                }
            }
        }
    }
    private func navigationMap()->PDFSynchronization? {
        guard !proofNeedsUpdate else {
            synchronizationMessage=L10n.text("Actualiza el PDF para sincronizarlo con los cambios del documento.");return nil
        }
        guard let map=compilation?.synchronization,map.documentID==document?.id,map.pdf==previewURL else {
            synchronizationMessage=L10n.text("Vuelve a componer el PDF para generar su mapa de sincronización.");return nil
        }
        return map
    }
    func locateSelectionInPDF() {
        editor?.finishEquationEditing();editor?.finishTableEditing()
        guard let blockID=selectedBlock else {synchronizationMessage=L10n.text("Selecciona un párrafo en el editor para localizarlo en el PDF.");return}
        setEditorMode(.combined)
        guard let map=navigationMap() else{return}
        beginNavigation(map:map,blockID:blockID,point:nil,page:proofPage)
    }
    func locatePDFSource(at point:CGPoint,page:Int) {
        guard let map=navigationMap() else{return}
        beginNavigation(map:map,blockID:nil,point:point,page:page)
    }
    private func beginNavigation(map:PDFSynchronization,blockID:UUID?,point:CGPoint?,page:Int) {
        cancelNavigation()
        let token=UUID(),version=editVersion
        navigationToken=token;synchronizing=true
        synchronizationMessage=L10n.text("Localizando párrafo…")
        navigationTask=Task {
            defer{if navigationToken==token {synchronizing=false}}
            do {
                let match:PDFSourceLocation?
                if let blockID {match=try await navigationService.locations(map,blockID,page).first}
                else if let point {match=try await navigationService.source(map,point,page)}
                else {match=nil}
                guard navigationToken==token,!Task.isCancelled,document?.id==map.documentID,editVersion==version,previewURL==map.pdf else{return}
                guard let match,document?.blocks.contains(where:{$0.id==match.blockID})==true else {
                    synchronizationMessage=L10n.text("No hay un párrafo editable asociado a esta posición. Prueba con texto del cuerpo del documento.");return
                }
                if blockID != nil {
                    proofPage=match.page;pdfNavigation=PDFNavigationRequest(pdf:map.pdf,location:match)
                    synchronizationMessage=L10n.text("Párrafo localizado en el PDF.")
                } else {
                    setEditorMode(.combined)
                    reveal(blockID:match.blockID,highlight:true)
                    synchronizationMessage=L10n.text("Párrafo localizado en el editor.")
                }
            } catch {
                if navigationToken==token,!Task.isCancelled {synchronizationMessage=error.localizedDescription}
            }
        }
    }
    private func cancelNavigation() {
        navigationTask?.cancel();navigationToken=UUID();synchronizing=false
        pdfNavigation=nil;synchronizationMessage=nil
    }
    func waitForNavigationForTesting()async {await navigationTask?.value}
    func completeDocumentResources() {
        guard let package=document?.template.package,let id=document?.id else{return}
        TemplateResourcePanel.choose { [self] urls in
            Task {
                do {
                    let updated=try await TemplateResourcePanel.complete(package,urls:urls)
                    guard document?.id==id else{return}
                    mutate(L10n.text("Completar recursos")){$0.template.package=updated}
                    previewIssue=nil;failedPreviewVersion=nil;scheduleAutomaticPreview()
                } catch {self.error=error.localizedDescription}
            }
        }
    }
    func renderEquation(_ id: UUID) {
        guard !renderingEquation, let node=document?.nodes.first(where: { $0.id == id && $0.kind == .equation }) else { return }
        guard let engine=Composer.detectedEngine(custom:UserDefaults.standard.string(forKey:"enginePath") ?? "") else {error=NabError.missingEngine.localizedDescription;return}
        let math=node.math, documentID=document?.id
        renderingEquation = true
        equationTask = Task {
            defer { renderingEquation = false }
            do {
                let result=try await Composer.compileMath(math,engine:engine)
                defer {Task {await Composer.discard(result)}}
                guard !Task.isCancelled, document?.id == documentID else{return}
                let image=try EquationTypesetter.image(from:result.pdf)
                if equationImages.count >= 32 { equationImages.removeAll() }
                equationImages[math]=image;revision += 1
            } catch {if !Task.isCancelled {self.failedEquationID=id;self.failedComposition=error as? CompositionFailure;self.error=error.localizedDescription}}
        }
    }
    private func discardProofs() {
        let proofs=retainedProofs;retainedProofs=[]
        Task {for proof in proofs {await Composer.discard(proof)}}
    }
    func cancelCompile() {
        cancelNavigation()
        automaticTask?.cancel();compileTask?.cancel();equationTask?.cancel()
        compileToken=UUID();compiling=false;automaticCompilation=false;preparingResources=false;resourceMessage=nil;failedEquationID=nil
    }
    func waitForEquationForTesting()async {await equationTask?.value}
    func waitForPreviewForTesting()async {await automaticTask?.value;await compileTask?.value}
    func autosaveForTestingCleanup() {metricsTask?.cancel();reviewTask?.cancel();navigationTask?.cancel();autosave?.cancel();citationTask?.cancel();automaticTask?.cancel();compileTask?.cancel()}
    func setTypewriterMode(_ enabled:Bool) {typewriterMode=enabled;preferences.set(enabled,forKey:"typewriterMode")}
    func openCheckpoint(_ snapshot: NabDocument) {
        beginDocumentChange()
        installDocument(snapshot)
        restoreSelection = true
        queueJournal(snapshot)
        changed()
        restorePreferredEditorMode()
    }
    func exportProject() {
        guard let d = document else { return }; let p = NSOpenPanel(); p.canChooseFiles = false; p.canChooseDirectories = true; p.canCreateDirectories = true; p.message = L10n.text("Selecciona la carpeta donde crear el proyecto LaTeX.")
        guard p.runModal() == .OK, let root = p.url else { return }
        let dest = root.appendingPathComponent("Naberius-"+String(d.id.uuidString.prefix(8))+"-"+String(Int(Date().timeIntervalSince1970)))
        Task { do { try await Self.exportDocument(d,to:dest); status = L10n.text("Proyecto LaTeX exportado"); NSWorkspace.shared.activateFileViewerSelecting([dest]) } catch { self.error = error.localizedDescription } }
    }
    @concurrent static func exportDocument(_ d: NabDocument,to url: URL) async throws { try LaTeX.writeProject(d,at:url) }
    func exportBibliography(csl: Bool) {
        guard let d = document else { return }; let p = NSSavePanel(); p.nameFieldStringValue = csl ? "referencias.json" : "referencias.bib"
        guard p.runModal() == .OK, let url = p.url else { return }
        do { let data = try csl ? Bibliography.cslJSON(d.references) : Data(Bibliography.bibTeX(d.references).utf8); try data.write(to:url,options:.atomic) } catch { self.error = error.localizedDescription }
    }
}

/// Extension filtering remains available while Launch Services refreshes a moved app bundle.
final class NabFilePanelFilter:NSObject,NSOpenSavePanelDelegate {
    func panel(_ sender:Any,shouldEnable url:URL)->Bool {
        if url.hasDirectoryPath || (try? url.resourceValues(forKeys:[.isDirectoryKey]).isDirectory)==true{return true}
        return url.pathExtension.lowercased()=="nab"
    }
}
