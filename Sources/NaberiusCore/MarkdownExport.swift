import Foundation

public struct MarkdownExport:Sendable {
    public let text:String
    public let resources:[TemplateFile]
    public let warnings:[String]
    public let metadata:Metadata
    public init(_ document:NabDocument)throws {
        try NabArchive.validate(document)
        var files:[TemplateFile]=[],issues=Set<String>(),footnotes:[String]=[]
        let index=DocumentIndex(document)
        let nodes=index.nodesByID
        let references=Dictionary(uniqueKeysWithValues:document.references.map{($0.id,$0)})
        func escaped(_ text:String)->String {
            text.reduce(into:""){result,c in if "\\`*_{}[]<>!#|~$-+.=()".contains(c){result += "\\"};result.append(c)}
        }
        func caption(_ n:AcademicNode)->String {[n.caption,n.note,n.source].filter{!$0.isEmpty}.map(escaped).joined(separator:"\n\n")}
        func node(_ n:AcademicNode)->String {
            switch n.kind {
            case .equation:
                if n.numbered {issues.insert(L10n.text("La numeración y las referencias de ecuaciones quedan como texto; el lector Markdown debe admitir matemáticas TeX."))}
                return n.inline ? "$"+LaTeX.equation(n.math)+"$" : "\n\n$$\n"+LaTeX.equation(n.math)+"\n$$\n\n"
            case .figure:
                guard let assetID=n.assetID,let asset=index.assetsByID[assetID] else{return ""}
                let ext=switch asset.mediaType {case "image/jpeg":"jpg";case "application/pdf":"pdf";case "image/tiff":"tiff";default:"png"}
                let path="assets/"+asset.id.uuidString+"."+ext
                if !files.contains(where:{$0.path==path}) {files.append(TemplateFile(path:path,data:asset.data))}
                if ext=="pdf" || ext=="tiff" {issues.insert(L10n.text("Algunas imágenes requieren un lector compatible con PDF o TIFF."))}
                return "\n\n!["+escaped(n.alt)+"]("+path+")\n\n"+caption(n)+"\n\n"
            case .table:
                issues.insert(L10n.text("Las tablas usan el formato de tablas Markdown; su estilo, ancho y numeración no se conservan."))
                let rows=n.rows.map{$0.map{escaped($0).replacingOccurrences(of:"\n",with:"<br>")}}
                guard let first=rows.first else{return ""}
                let header=n.header ? first : Array(repeating:"",count:first.count)
                let body=n.header ? Array(rows.dropFirst()) : rows
                return "\n\n"+([header,Array(repeating:"---",count:first.count)]+body).map{"| "+$0.joined(separator:" | ")+" |"}.joined(separator:"\n")+"\n\n"+caption(n)+"\n\n"
            case .citation:
                issues.insert(L10n.text("Las citas y la bibliografía son texto estático; references.bib y references.json conservan los registros."))
                let entries=n.referenceIDs.map{id in references[id].map{escaped($0.authors)+", "+escaped($0.year)} ?? "?"}.joined(separator:"; ")+(n.locator.isEmpty ? "" : ", "+escaped(n.locator))
                return escaped(n.prefix)+(n.narrative ? entries : "["+entries+"]")+escaped(n.suffix)
            case .footnote:
                issues.insert(L10n.text("Las notas al pie requieren un lector Markdown con soporte de notas."))
                let id="note-"+n.id.uuidString;footnotes.append("[^"+id+"]: "+escaped(n.note).replacingOccurrences(of:"\n",with:"\n    "));return "[^"+id+"]"
            case .crossReference:
                issues.insert(L10n.text("Las referencias cruzadas quedan como texto estático."));return escaped(index.crossReference(n.targetID))
            case .separator:return "\n\n---\n\n"
            case .contents,.figureList,.tableList:
                issues.insert(L10n.text("Los índices automáticos no se exportan; deben regenerarse en el destino."));return ""
            }
        }
        func run(_ r:TextRun)->String {
            if let id=r.nodeID,let n=nodes[id] {return node(n)}
            var value=escaped(r.text.replacingOccurrences(of:"\u{fffc}",with:""))
            if r.script != 0 {issues.insert(L10n.text("Los superíndices y subíndices de texto pierden su posición."))}
            if r.bold {value="**"+value+"**"};if r.italic {value="*"+value+"*"}
            if let link=r.link,let url=URL(string:link),["http","https","mailto"].contains(url.scheme?.lowercased() ?? "") {
                let safe=link.replacingOccurrences(of:"(",with:"%28").replacingOccurrences(of:")",with:"%29").replacingOccurrences(of:" ",with:"%20").replacingOccurrences(of:"\n",with:"%0A").replacingOccurrences(of:"\r",with:"%0D")
                value="["+value+"]("+safe+")"
            } else if r.link != nil {issues.insert(L10n.text("Se omitieron enlaces con esquemas no compatibles."))}
            return value
        }
        var sections=document.blocks.map {block in
            let value=block.semanticRuns.map(run).joined()
            return switch block.style {
            case .title:"# "+value
            case .subtitle:"*"+value+"*"
            case .heading1,.heading2,.heading3,.heading4,.appendix:String(repeating:"#",count:min(6,(block.style.headingLevel ?? 1)+1))+" "+value
            case .quote:value.components(separatedBy:"\n").map{"> "+$0}.joined(separator:"\n")
            case .bullet:"- "+value.replacingOccurrences(of:"\n",with:"\n  ")
            case .numbered:"1. "+value.replacingOccurrences(of:"\n",with:"\n   ")
            case .pageBreak: "\n---\n"
            default:value
            }
        }
        if !document.metadata.abstract.isEmpty {sections.insert("## Abstract\n\n"+escaped(document.metadata.abstract),at:min(1,sections.count))}
        if !footnotes.isEmpty {sections.append(footnotes.joined(separator:"\n\n"))}
        if !document.references.isEmpty {
            sections.append("## "+L10n.text("Referencias")+"\n\n"+document.references.map{"- "+[$0.authors,$0.year,$0.title,$0.container,$0.doi].filter{!$0.isEmpty}.map(escaped).joined(separator:". ")}.joined(separator:"\n"))
        }
        if !(document.reviewNotes ?? []).isEmpty {issues.insert(L10n.text("Las notas de revisión se conservan en .nab; no se incluyen en Markdown."))}
        issues.insert(L10n.text("Markdown no conserva la plantilla editorial, paginación, columnas, fuentes ni numeración automática. Conserva el .nab como original."))
        metadata=document.metadata
        text=sections.joined(separator:"\n\n")+"\n";resources=files;warnings=issues.sorted()
    }
    public func write(to directory:URL,references:[Reference])throws {
        try Task.checkCancellation()
        guard !FileManager.default.fileExists(atPath:directory.path) else{throw NabError.invalid(L10n.text("La carpeta de exportación ya existe."))}
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        do {
            try text.write(to:directory.appendingPathComponent("document.md"),atomically:true,encoding:.utf8)
            for file in resources {try Task.checkCancellation();let url=directory.appendingPathComponent(file.path);try FileManager.default.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true);try file.data.write(to:url,options:.atomic)}
            try JSONEncoder().encode(metadata).write(to:directory.appendingPathComponent("metadata.json"),options:.atomic)
            try Bibliography.cslJSON(references).write(to:directory.appendingPathComponent("references.json"),options:.atomic)
            try Bibliography.bibTeX(references).write(to:directory.appendingPathComponent("references.bib"),atomically:true,encoding:.utf8)
            try Task.checkCancellation()
            try warnings.joined(separator:"\n\n").write(to:directory.appendingPathComponent("EXPORT-REPORT.txt"),atomically:true,encoding:.utf8)
        } catch {try? FileManager.default.removeItem(at:directory);throw error}
    }
}
