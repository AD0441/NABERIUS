import Foundation

/// A small native log reader. Only explicit file:line locations in the generated
/// source map become editor targets; wrapped text and TeX's file stack never guess one.
public enum CompositionDiagnostics {
    private static let locationPattern=try? NSRegularExpression(pattern:#"^(?:"([^"]+\.(?:tex|sty|cls|bib|bbl))"|(.+?\.(?:tex|sty|cls|bib|bbl))):(\d+):\s*(.*)$"#)
    private static let warningPattern=try? NSRegularExpression(pattern:#"^(?:(?:LaTeX(?:3| Font)? Warning:)|(?:(Package|Class|Module) ([^\s]+) Warning:))\s*(.*)$"#)
    private struct Header {
        let message:String
        let severity:ReviewDiagnostic.Severity
        let title:String
        let detail:String
        let path:String?
        let line:String?
        let package:String?
    }
    private struct Entry {
        let header:Header
        let target:ReviewDiagnostic.Target?
        let location:String
        var evidence:[String]
        var signature:String {header.title+"|"+header.message.split(whereSeparator:{$0.isWhitespace}).joined(separator:" ")}
    }
    public static func parse(log:String,sources:[UUID:URL],workingDirectory:URL)->[ReviewDiagnostic] {
        let root=workingDirectory.standardizedFileURL
        let allowed=Dictionary(sources.map{($0.value.standardizedFileURL.path,$0.key)},uniquingKeysWith:{first,_ in first})
        let lines=log.components(separatedBy:.newlines)
        var entries:[Entry]=[],indices:[String:Int]=[:]
        var index=0
        while index<lines.count {
            let first=lines[index];index += 1
            guard let header=header(first) else{continue}
            var evidence=[first],size=first.utf8.count
            while index<lines.count,evidence.count<20,size<8192 {
                let next=lines[index]
                guard !next.trimmingCharacters(in:.whitespaces).isEmpty,Self.header(next)==nil else{break}
                let trimmed=next.trimmingCharacters(in:.whitespaces)
                guard !trimmed.hasPrefix("note:"),!trimmed.hasPrefix("Output written"),!trimmed.hasPrefix("Transcript written") else{break}
                let packageContinuation=header.package.map{trimmed.hasPrefix("("+$0+")")} ?? false
                let indented=next.first?.isWhitespace==true
                let wrapped=evidence.last?.count==79 && !trimmed.hasPrefix("(") && !trimmed.hasPrefix(")")
                guard header.severity == .error || packageContinuation || indented || wrapped else{break}
                evidence.append(next);size += next.utf8.count;index += 1
            }
            var target:ReviewDiagnostic.Target?
            var location=""
            if let path=header.path {
                let file=URL(fileURLWithPath:path,relativeTo:root).standardizedFileURL
                location=file.path+":"+(header.line ?? "")
                if let id=allowed[file.path] {target = .block(id)}
            }
            let entry=Entry(header:header,target:target,location:location,evidence:evidence)
            let key=entry.signature+"|"+location
            if let previous=indices[key] {
                if evidence.joined().count>entries[previous].evidence.joined().count {entries[previous]=entry}
            } else {indices[key]=entries.count;entries.append(entry)}
        }
        // Tectonic's console and main.log can repeat the same message. Retain each
        // explicit location; suppress an unlocated echo only if one location matches.
        var locations:[String:Set<String>]=[:]
        for entry in entries where !entry.location.isEmpty {locations[entry.signature,default:[]].insert(entry.location)}
        return entries.filter{!$0.location.isEmpty || locations[$0.signature]?.count != 1}.enumerated().map {index,entry in
            ReviewDiagnostic(id:"tex-\(index)",severity:entry.header.severity,title:entry.header.title,detail:entry.header.detail,target:entry.target,evidence:entry.evidence.joined(separator:"\n"))
        }
    }
    private static func captures(_ regex:NSRegularExpression?,in text:String)->[String]? {
        guard let regex,let match=regex.firstMatch(in:text,range:NSRange(text.startIndex...,in:text)) else{return nil}
        return (1..<match.numberOfRanges).map {index in Range(match.range(at:index),in:text).map{String(text[$0])} ?? ""}
    }
    private static func header(_ raw:String)->Header? {
        var text=raw.trimmingCharacters(in:.whitespaces),explicitError=false,explicitWarning=false
        if text.hasPrefix("error: ") {explicitError=true;text=String(text.dropFirst(7))}
        else if text.hasPrefix("warning: ") {explicitWarning=true;text=String(text.dropFirst(9))}
        else if text.hasPrefix("! ") {explicitError=true;text=String(text.dropFirst(2))}
        var path:String?,line:String?
        // Tectonic and file-line-error output; quoted paths may contain spaces.
        if let location=captures(locationPattern,in:text) {
            path=location[0].isEmpty ? location[1] : location[0];line=location[2];text=location[3]
        }
        let lower=text.lowercased()
        let warning=captures(warningPattern,in:text)
        let isWarning=explicitWarning || warning != nil
        let isError=explicitError || lower.hasPrefix("latex error:") || lower.hasPrefix("runaway argument") || (path != nil && !isWarning)
        let title:String,detail:String,severity:ReviewDiagnostic.Severity
        if isError {
            title=L10n.text("Error de composición")
            detail=L10n.text("LaTeX no pudo completar esta composición. Revisa el registro y conserva el último PDF válido mientras corriges el documento.")
            severity = .error
        } else if lower.hasPrefix("overfull ") {
            title=L10n.text("Contenido que desborda");detail=L10n.text("LaTeX detectó contenido que excede el espacio disponible. Revisa el ancho de texto, tabla o fórmula en el PDF.");severity = .warning
        } else if lower.hasPrefix("underfull ") {
            title=L10n.text("Espaciado de composición por revisar");detail=L10n.text("LaTeX dejó espacio irregular en una línea o página. Comprueba su aspecto en el PDF antes de cambiar el contenido.");severity = .warning
        } else if lower.contains("undefined") && (lower.contains("reference") || lower.contains("citation")) && (isWarning || lower.hasPrefix("latex warning:")) {
            title=L10n.text("Referencia o cita sin resolver en LaTeX");detail=L10n.text("Comprueba el destino o los datos bibliográficos. Consulta el registro si el aviso procede de la plantilla.");severity = .warning
        } else if lower.hasPrefix("missing character:") || lower.contains("does not contain requested") {
            title=L10n.text("Glifo ausente");detail=L10n.text("La fuente no pudo representar un carácter. Revisa el símbolo y los recursos tipográficos de la plantilla.");severity = .warning
        } else if lower.contains("not in cache") || lower.contains("could not locate") || lower.contains("not loadable") || (isWarning && lower.contains("not found")) {
            title=L10n.text("Recurso de LaTeX ausente");detail=L10n.text("Consulta el nombre del archivo o fuente en el registro. Los recursos de la plantilla pueden requerir preparación explícita.");severity = isWarning ? .warning : .error
        } else if isWarning {
            title=L10n.text("Aviso de LaTeX o de la plantilla");detail=L10n.text("LaTeX o un paquete de la plantilla emitió este aviso. Lee su contexto y comprueba el resultado en el PDF.");severity = .warning
        } else {return nil}
        return Header(message:text,severity:severity,title:title,detail:detail,path:path,line:line,package:warning.flatMap{$0[1].isEmpty ? nil : $0[1]})
    }
}
