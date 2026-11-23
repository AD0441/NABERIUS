import Foundation

public struct ReviewDiagnostic: Identifiable, Equatable, Sendable {
    public enum Severity: String, Sendable { case error, warning }
    public enum Target: Equatable, Sendable { case block(UUID), node(UUID, block: UUID), reference(UUID) }
    public let id: String
    public let severity: Severity
    public let title: String
    public let detail: String
    public let target: Target?
    public let evidence: String
    public init(id: String, severity: Severity = .warning, title: String, detail: String, target: Target? = nil, evidence: String = "") {
        self.id=id;self.severity=severity;self.title=title;self.detail=detail;self.target=target;self.evidence=evidence
    }
}

/// Derived, transient results. The portable document never stores review state.
public struct DocumentReview: Sendable {
    public let documentID: UUID
    public let version: Int
    public let findings: [ReviewDiagnostic]
    @concurrent public static func check(_ document: NabDocument, version: Int) async throws -> Self {
        try Task.checkCancellation()
        let nodes=Dictionary(document.nodes.map{($0.id,$0)},uniquingKeysWith:{first,_ in first})
        let assets=Set(document.assets.filter{!$0.data.isEmpty}.map(\.id))
        let references=Set(document.references.map(\.id))
        let headings=Set(document.blocks.filter{$0.style.headingLevel != nil}.map(\.id))
        let placed=Set(document.blocks.flatMap(\.runs).compactMap(\.nodeID))
        let numbered=Set(document.nodes.filter{placed.contains($0.id) && [.figure,.table,.equation].contains($0.kind) && ($0.kind != .equation || ($0.numbered && !$0.inline))}.map(\.id))
        var findings:[ReviewDiagnostic]=[]
        var visited=Set<UUID>()
        for block in document.blocks {
            try Task.checkCancellation()
            for run in block.runs {
                guard let id=run.nodeID,visited.insert(id).inserted else{continue}
                guard let node=nodes[id] else {
                    findings.append(.init(id:"object-\(id)",severity:.error,title:L10n.text("Objeto ausente"),detail:L10n.text("Este párrafo apunta a un objeto que ya no está en el documento."),target:.block(block.id)))
                    continue
                }
                let target=ReviewDiagnostic.Target.node(id,block:block.id)
                switch node.kind {
                case .crossReference:
                    if node.targetID.map({headings.contains($0) || numbered.contains($0)}) != true {
                        findings.append(.init(id:"target-\(id)",severity:.error,title:L10n.text("Referencia cruzada sin destino"),detail:L10n.text("Elige un título, figura, tabla o ecuación disponible en las propiedades del objeto."),target:target))
                    }
                case .citation:
                    if node.referenceIDs.isEmpty || node.referenceIDs.contains(where:{!references.contains($0)}) {
                        findings.append(.init(id:"citation-\(id)",severity:.error,title:L10n.text("Cita con referencias ausentes"),detail:L10n.text("Selecciona de nuevo las fuentes de esta cita desde sus propiedades."),target:target))
                    }
                case .figure:
                    if node.assetID.map({assets.contains($0)}) != true {
                        findings.append(.init(id:"image-\(id)",severity:.error,title:L10n.text("Imagen ausente"),detail:L10n.text("Vuelve a elegir el archivo de esta figura desde sus propiedades."),target:target))
                    }
                default: break
                }
            }
        }
        let referenceByID=Dictionary(document.references.map{($0.id,$0)},uniquingKeysWith:{first,_ in first})
        var matches:[String:UUID]=[:]
        for reference in document.references {
            try Task.checkCancellation()
            var missing:[String]=[]
            if clean(reference.title).isEmpty {missing.append(L10n.text("título"))}
            // Anonymous works, institutional authors and undated sources are legitimate.
            // Warn about type-specific publication data, never demand DOI or personal authors.
            if ["article-journal","chapter","paper-conference"].contains(reference.type),clean(reference.container).isEmpty {missing.append(L10n.text("revista / libro / actas"))}
            if ["book","chapter","report","thesis"].contains(reference.type),clean(reference.publisher).isEmpty {missing.append(L10n.text("editorial / institución"))}
            if reference.type=="webpage",clean(reference.url).isEmpty {missing.append(L10n.text("URL"))}
            if !missing.isEmpty {
                findings.append(.init(id:"fields-\(reference.id)",title:L10n.text("Datos bibliográficos por revisar"),detail:L10n.format("%@ · Comprueba: %@. Algunas fuentes pueden omitir estos datos legítimamente.",reference.title.isEmpty ? L10n.text("Sin título") : reference.title,missing.joined(separator:", ")),target:.reference(reference.id)))
            }
            if let warnings=reference.imported?.warnings,!warnings.isEmpty {
                findings.append(.init(id:"import-\(reference.id)",title:L10n.text("Avisos de importación bibliográfica"),detail:L10n.text("Estos avisos describen la importación original. Comprueba los datos actuales y los campos conservados en el registro.")+"\n"+warnings.joined(separator:"\n"),target:.reference(reference.id)))
            }
            let doi=normalizedDOI(reference.doi)
            let title=clean(reference.title),author=clean(reference.authors),year=clean(reference.year)
            let keys=([doi.isEmpty ? nil : "doi:"+doi, title.isEmpty || author.isEmpty || year.isEmpty ? nil : "work:"+title+"|"+author+"|"+year]).compactMap{$0}
            if let other=keys.compactMap({matches[$0]}).first,let original=referenceByID[other] {
                findings.append(.init(id:"duplicate-\(reference.id)",title:L10n.text("Posible referencia duplicada"),detail:L10n.format("«%@» coincide con «%@». Compara ambos registros antes de eliminar alguno.",reference.title,original.title),target:.reference(reference.id)))
            }
            for key in keys {if matches[key]==nil {matches[key]=reference.id}}
        }
        return Self(documentID:document.id,version:version,findings:findings)
    }
    private static func clean(_ value:String)->String {
        value.folding(options:[.caseInsensitive,.diacriticInsensitive],locale:Locale(identifier:"en_US_POSIX")).split(whereSeparator:{$0.isWhitespace}).joined(separator:" ")
    }
    private static func normalizedDOI(_ value:String)->String {
        var result=clean(value)
        for prefix in ["https://doi.org/","http://doi.org/","https://dx.doi.org/","http://dx.doi.org/","doi:"] where result.hasPrefix(prefix) {result=String(result.dropFirst(prefix.count))}
        return result.trimmingCharacters(in:.whitespacesAndNewlines)
    }
}

/// Parses the retained TeX log while the immutable generated source map still exists.
/// A location is accepted only for a mapped generated file. main.tex and editorial files
/// cannot be converted into guessed editor positions.
public enum CompositionDiagnostics {
    public static func parse(log:String,sources:[UUID:URL],workingDirectory:URL)->[ReviewDiagnostic] {
        var result:[ReviewDiagnostic]=[]
        var seen=Set<String>()
        var locatedMessages=Set<String>()
        var messages:[String:String]=[:]
        let root=workingDirectory.standardizedFileURL
        let allowed=Dictionary(uniqueKeysWithValues:sources.map{($0.value.standardizedFileURL.path,$0.key)})
        let location=try! NSRegularExpression(pattern:#"(?:^|\s)([^\s:]+\.tex):(\d+):\s*(.*)"#)
        for line in log.components(separatedBy:.newlines) {
            let lower=line.lowercased()
            let title:String,detail:String,severity:ReviewDiagnostic.Severity
            if lower.contains("overfull ") {
                title=L10n.text("Contenido que desborda");detail=L10n.text("LaTeX detectó contenido que excede el espacio disponible. Revisa el ancho de texto, tabla o fórmula en el PDF.");severity = .warning
            } else if lower.contains("undefined") && (lower.contains("reference") || lower.contains("citation")) {
                title=L10n.text("Referencia o cita sin resolver en LaTeX");detail=L10n.text("Comprueba el destino o los datos bibliográficos. Consulta el registro si el aviso procede de la plantilla.");severity = .warning
            } else if lower.contains("missing character:") || lower.contains("does not contain requested") {
                title=L10n.text("Glifo ausente");detail=L10n.text("La fuente no pudo representar un carácter. Revisa el símbolo y los recursos tipográficos de la plantilla.");severity = .warning
            } else if lower.contains("not found") || lower.contains("not in cache") || lower.contains("could not locate") || lower.contains("not loadable") {
                title=L10n.text("Recurso de LaTeX ausente");detail=L10n.text("Consulta el nombre del archivo o fuente en el registro. Los recursos de la plantilla pueden requerir preparación explícita.");severity = .error
            } else if lower.contains("error:") || lower.hasPrefix("! ") {
                title=L10n.text("Error de composición");detail=L10n.text("LaTeX no pudo completar esta composición. Revisa el registro y conserva el último PDF válido mientras corriges el documento.");severity = .error
            } else {continue}
            var target:ReviewDiagnostic.Target?
            var message=line.trimmingCharacters(in:.whitespaces)
            for prefix in ["warning: ","error: ","! "] where message.hasPrefix(prefix) {message=String(message.dropFirst(prefix.count))}
            if let match=location.firstMatch(in:line,range:NSRange(line.startIndex...,in:line)),let path=Range(match.range(at:1),in:line) {
                let file=URL(fileURLWithPath:String(line[path]),relativeTo:root).standardizedFileURL
                if let id=allowed[file.path] {target = .block(id)}
                if let range=Range(match.range(at:3),in:line) {message=String(line[range])}
            }
            let signature=title+"|"+message
            if target != nil {locatedMessages.insert(signature)}
            let key=signature+"|"+String(describing:target)
            if seen.insert(key).inserted {
                let id="tex-\(result.count)"
                messages[id]=signature
                result.append(.init(id:id,severity:severity,title:title,detail:detail,target:target,evidence:line))
            }
        }
        return result.filter {item in item.target != nil || !locatedMessages.contains(messages[item.id] ?? "")}
    }
}
