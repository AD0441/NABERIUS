import Foundation

public struct TemplateProof:Codable,Equatable,Sendable {
    public enum Status:String,Codable,Sendable {case ready,needsResources,incompatible,failed}
    public let key:String
    public let status:Status
    public let completedAt:Date
    public let engineVersion:String
    public let detail:String
    public let log:String
    public let elapsed:TimeInterval
    public let pdfSHA256:String?
}
public enum TemplateProbe {
    public static let revision="naberius-template-proof-2"
    public static func document(_ template:DocumentTemplate)->NabDocument {
        var document=NabDocument(template:template)
        if let package=template.package {document.metadata=package.initialMetadata()}
        document.metadata.title=L10n.text("Prueba local de plantilla")
        document.metadata.abstract=L10n.text("Documento sintético para comprobar texto, fórmulas y tablas con esta plantilla. No modifica el documento abierto.")
        document.blocks=[Block(document.metadata.title,style:.title),Block(L10n.text("Composición de prueba"),style:.heading1)]
        for index in 1...5 {document.blocks.append(Block(L10n.format("Párrafo %@. Esta prueba permite revisar la fuente, los márgenes y el recorrido del texto en una o dos columnas. Las palabras con acentos y los símbolos se conservan en el PDF.",index)))}
        var equation=AcademicNode(.equation)
        var fraction=MathTerm(kind:.fraction);fraction.children=[MathTerm("α+β"),MathTerm("2")]
        equation.math.root=fraction;document.insert(equation)
        var reference=AcademicNode(.crossReference);reference.targetID=equation.id;document.insert(reference)
        var table=AcademicNode(.table);table.caption=L10n.text("Resultados de prueba");table.rows=[[L10n.text("Variable"),L10n.text("Valor")],[L10n.text("Alfa"),"1"],[L10n.text("Beta"),"2"]];table.normalizeTableIdentity();document.insert(table)
        document.blocks.append(Block(L10n.text("Fin del documento de prueba.")))
        document.schemaVersion=document.minimumSchemaVersion
        return document
    }
    public static func referencePath(_ template:DocumentTemplate)->String? {
        guard let package=template.package,package.previewPDF != nil else{return nil}
        return (package.plan.mainFile as NSString).deletingPathExtension+".pdf"
    }
    public static func incompatible(_ template:DocumentTemplate)->String? {
        guard let package=template.package else{return nil}
        if package.plan.requiredEngine != "tectonic" || package.plan.bibliographyBackend=="biber" {
            return L10n.text("La composición integrada no admite el motor o el sistema bibliográfico de este paquete. Sus archivos se conservan.")
        }
        return nil
    }
    public static func templateSignature(_ template:DocumentTemplate)throws->String {
        let encoder=JSONEncoder();encoder.outputFormatting = .sortedKeys
        return TectonicRuntime.digest(try encoder.encode(template))
    }
    @concurrent public static func resourceSignature(directory:URL=TectonicRuntime.cacheDirectory)async throws->String {
        let manager=FileManager.default
        guard manager.fileExists(atPath:directory.path) else{return TectonicRuntime.digest(Data("empty-cache".utf8))}
        let keys:Set<URLResourceKey>=[.fileSizeKey,.contentModificationDateKey,.isRegularFileKey,.isSymbolicLinkKey]
        guard let enumerator=manager.enumerator(at:directory,includingPropertiesForKeys:Array(keys),options:[.skipsHiddenFiles]) else {
            throw NabError.invalid(L10n.text("No se pudo comprobar la caché local de LaTeX."))
        }
        var records:[String]=[]
        while let url=enumerator.nextObject() as? URL {
            try Task.checkCancellation()
            guard records.count<100000 else{throw NabError.invalid(L10n.text("La caché de LaTeX supera el límite de comprobación."))}
            let values=try url.resourceValues(forKeys:keys)
            guard values.isSymbolicLink != true else{enumerator.skipDescendants();continue}
            if values.isRegularFile==true {
                records.append(String(url.path.dropFirst(directory.path.count))+"|\(values.fileSize ?? 0)|\(values.contentModificationDate?.timeIntervalSince1970 ?? 0)")
            }
        }
        return TectonicRuntime.digest(Data(records.sorted().joined(separator:"\n").utf8))
    }
    public static func cacheKey(template:String,engine:String,resources:String)->String {
        TectonicRuntime.digest(Data([revision,template,engine,resources].joined(separator:"|").utf8))
    }
}
/// Owns only generated proofs, never editorial ZIPs or user documents.
public actor TemplateProofStore {
    public let directory:URL
    public init(directory:URL) {self.directory=directory}
    private func key(_ template:DocumentTemplate,_ engine:TectonicIdentity,_ resources:URL)async throws->String {
        TemplateProbe.cacheKey(template:try TemplateProbe.templateSignature(template),engine:engine.sha256,resources:try await TemplateProbe.resourceSignature(directory:resources))
    }
    public func cached(_ template:DocumentTemplate,engine:TectonicIdentity,resources:URL=TectonicRuntime.cacheDirectory)async throws->TemplateProof? {
        let key=try await key(template,engine,resources)
        guard let data=try? Data(contentsOf:directory.appendingPathComponent(key+".json")),data.count<100000,
              let result=try? JSONDecoder().decode(TemplateProof.self,from:data),result.key==key else{return nil}
        if result.status == .ready {
            guard let attributes=try? FileManager.default.attributesOfItem(atPath:pdfURL(result).path),let size=attributes[.size] as? Int,(1...32*1024*1024).contains(size),
                  let pdf=try? Data(contentsOf:pdfURL(result),options:.mappedIfSafe),pdf.starts(with:Data("%PDF-".utf8)),TectonicRuntime.digest(pdf)==result.pdfSHA256 else{return nil}
        }
        return result
    }
    public func pdfURL(_ proof:TemplateProof)->URL {directory.appendingPathComponent(proof.key+".pdf")}
    public func generate(_ template:DocumentTemplate,engine:TectonicIdentity,prepare:Bool=false,resources:URL=TectonicRuntime.cacheDirectory)async throws->TemplateProof {
        let started=Date(),document=TemplateProbe.document(template)
        var compilation:Compilation?,status:TemplateProof.Status = .ready,detail="",log=""
        if let unsupported=TemplateProbe.incompatible(template) {status = .incompatible;detail=unsupported}
        else {
            do {
                if prepare {try await Composer.prepareResources(document,engine:engine.url,cacheDirectory:resources)}
                compilation=try await Composer.compile(document,engine:engine.url,cacheDirectory:resources)
                let warnings=compilation?.diagnostics.filter{$0.severity == .warning || $0.severity == .error}.count ?? 0
                if warnings==0 {detail=L10n.text("Prueba generada y comprobada sin conexión con esta plantilla.")}
                else if warnings==1 {detail=L10n.text("PDF generado sin conexión con un aviso. Revisa el registro.")}
                else {detail=L10n.format("PDF generado sin conexión con %@ avisos. Revisa el registro.",warnings)}
                log=compilation?.log ?? ""
            } catch is CancellationError {throw CancellationError()}
            catch NabError.cancelled {throw NabError.cancelled}
            catch let failure as CompositionFailure {status=failure.canPrepareResources ? .needsResources : .failed;detail=failure.summary;log=failure.log}
            catch {status = .failed;detail=error.localizedDescription}
        }
        do {
            try Task.checkCancellation()
            guard try await TectonicRuntime.inspect(engine.url).sha256==engine.sha256 else{throw NabError.invalid(L10n.text("El motor cambió durante la prueba. Vuelve a comprobar la plantilla."))}
            let key=try await key(template,engine,resources)
            let pdf=try compilation.map{try Data(contentsOf:$0.pdf)}
            if let pdf,pdf.count>32*1024*1024 {throw NabError.invalid(L10n.text("La prueba PDF supera el límite de la caché local."))}
            let result=TemplateProof(key:key,status:status,completedAt:Date(),engineVersion:engine.version,detail:detail,log:String(log.suffix(40000)),elapsed:Date().timeIntervalSince(started),pdfSHA256:pdf.map(TectonicRuntime.digest))
            try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
            if let pdf {try pdf.write(to:pdfURL(result),options:.atomic)}
            try JSONEncoder().encode(result).write(to:directory.appendingPathComponent(key+".json"),options:.atomic)
            try prune(keeping:key)
            if let compilation {await Composer.discard(compilation)}
            return result
        } catch {if let compilation {await Composer.discard(compilation)};throw error}
    }
    private func prune(keeping:String)throws {
        let files=try FileManager.default.contentsOfDirectory(at:directory,includingPropertiesForKeys:[.contentModificationDateKey,.fileSizeKey])
        let records=files.filter{$0.pathExtension=="json" && $0.deletingPathExtension().lastPathComponent.range(of:#"^[a-f0-9]{64}$"#,options:.regularExpression) != nil}.sorted{((try? $0.resourceValues(forKeys:[.contentModificationDateKey]).contentModificationDate) ?? .distantPast)>((try? $1.resourceValues(forKeys:[.contentModificationDateKey]).contentModificationDate) ?? .distantPast)}
        var count=0,bytes=0
        for record in records {
            let name=record.deletingPathExtension().lastPathComponent,pdf=directory.appendingPathComponent(name+".pdf")
            let size=(try? pdf.resourceValues(forKeys:[.fileSizeKey]).fileSize) ?? 0
            count += 1;bytes += size
            if name != keeping && (count>24 || bytes>128*1024*1024) {try? FileManager.default.removeItem(at:record);try? FileManager.default.removeItem(at:pdf)}
        }
    }
}
