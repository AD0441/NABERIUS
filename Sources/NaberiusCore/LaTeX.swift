import Foundation

public enum LaTeX {
    public static func escape(_ text: String) -> String {
        text.map { c in switch c {
        case "\\": "\\textbackslash{}"; case "{": "\\{"; case "}": "\\}"; case "$": "\\$"; case "&": "\\&"; case "%": "\\%"; case "#": "\\#"; case "_": "\\_"; case "~": "\\textasciitilde{}"; case "^": "\\textasciicircum{}"; case "\u{fffc}": ""; default: String(c)
        }}.joined()
    }
    public static func mathText(_ text: String) -> String {
        let greek:[Character:String] = [
            "α":"\\alpha ","β":"\\beta ","γ":"\\gamma ","δ":"\\delta ","ε":"\\epsilon ","η":"\\eta ","θ":"\\theta ","ι":"\\iota ","κ":"\\kappa ","λ":"\\lambda ","μ":"\\mu ","ν":"\\nu ","ξ":"\\xi ","π":"\\pi ","ρ":"\\rho ","σ":"\\sigma ","τ":"\\tau ","υ":"\\upsilon ","φ":"\\phi ","χ":"\\chi ","ψ":"\\psi ","ω":"\\omega ",
            "Γ":"\\Gamma ","Δ":"\\Delta ","Θ":"\\Theta ","Λ":"\\Lambda ","Ξ":"\\Xi ","Π":"\\Pi ","Σ":"\\Sigma ","Υ":"\\Upsilon ","Φ":"\\Phi ","Ψ":"\\Psi ","Ω":"\\Omega ",
            "∞":"\\infty ","×":"\\times ","÷":"\\div ","≤":"\\leq ","≥":"\\geq ","≠":"\\neq ","∂":"\\partial ","∇":"\\nabla ","∈":"\\in ","ℝ":"\\mathbb{R}","ℕ":"\\mathbb{N}","ℤ":"\\mathbb{Z}","ζ":"\\zeta ","±":"\\pm ","·":"\\cdot ","≈":"\\approx ","≡":"\\equiv ","⊥":"\\perp ","∥":"\\parallel ","∑":"\\sum ","∫":"\\int ","∉":"\\notin ","∪":"\\cup ","∩":"\\cap ","⊂":"\\subset ","⊆":"\\subseteq ","∅":"\\emptyset ","∀":"\\forall ","∃":"\\exists ","→":"\\rightarrow ","←":"\\leftarrow ","↔":"\\leftrightarrow ","⇒":"\\Rightarrow ","⇔":"\\Leftrightarrow ","ℂ":"\\mathbb{C}","ℚ":"\\mathbb{Q}"
        ]
        return text.map { c in if let g = greek[c] { g } else if c.isLetter || c.isNumber || "+-=().,[] ".contains(c) { String(c) } else { "\\text{\(escape(String(c)))}" } }.joined()
    }
    public static func equation(_ m:MathExpression)->String {
        let root=m.root
        if let structure=m.structure,(try? structure.validate())==nil {return "\\square"}
        func render(_ term:MathTerm)->String {
            let v=term.children.map(render)
            func limit(_ index:Int)->String {
                let child=term.children[index]
                return child.kind == .text && child.text.isEmpty ? "" : v[index]
            }
            return switch term.kind {
            case .text:term.text.isEmpty && m.structure != nil ? "\\square" : mathText(term.text)
            case .sequence:v.joined(separator:" ")
            case .fraction:"\\frac{\(v[0])}{\(v[1])}"
            case .root:"\\sqrt{\(v[0])}"
            case .power:"{\(v[0])}^{\(v[1])}"
            case .subscripted:"{\(v[0])}_{\(v[1])}"
            case .sum:"\\sum_{\(limit(1))}^{\(limit(2))} \(v[0])"
            case .integral:"\\int_{\(limit(2))}^{\(limit(3))} \(v[0])\\,d\(v[1])"
            case .matrix:"\\begin{bmatrix}"+(0..<term.rows).map{v[($0*term.columns)..<(($0+1)*term.columns)].joined(separator:" & ")}.joined(separator:" \\\\ ")+"\\end{bmatrix}"
            case .aligned:"\\begin{aligned}"+(0..<term.rows).map{v[($0*term.columns)..<(($0+1)*term.columns)].joined(separator:" & ")}.joined(separator:" \\\\ ")+"\\end{aligned}"
            }
        }
        return render(root)
    }
    /// Typographic logos are derived display, while the document keeps the original text.
    public static func bodyText(_ text: String) -> String {
        let ns = text as NSString
        var result = "", offset = 0
        for logo in DocumentTypography.logos(in: text) {
            result += escape(ns.substring(with: NSRange(location: offset, length: logo.range.location-offset)))
            result += logo.isLaTeX ? "\\LaTeX{}" : "\\TeX{}"
            offset = NSMaxRange(logo.range)
        }
        return result + escape(ns.substring(from: offset))
    }
    static func fontSetup(_ font: String) -> [String] {
        if DocumentTypography.safeFont(font) == DocumentTypography.defaultFont {
            return ["\\usepackage{fontspec}", "\\defaultfontfeatures{Ligatures=TeX}", "\\setmainfont[Path=fonts/,BoldFont=lmroman10-bold.otf,ItalicFont=lmroman10-italic.otf,BoldItalicFont=lmroman10-bolditalic.otf]{lmroman10-regular.otf}"]
        }
        return ["\\usepackage{fontspec}", "\\setmainfont{\(DocumentTypography.safeFont(font))}"]
    }
    public static func source(_ d: NabDocument, citations: CitationOutput = CitationOutput()) -> String {
        renderedSource(d,citations:citations,blockOutput:nil)
    }
    static func renderedSource(_ d:NabDocument,citations:CitationOutput,blockOutput:((Block,String)->String)?)->String {
        if let package=d.template.package {return package.renderedSource(d,citations:citations,blockOutput:blockOutput)}
        let t = d.template, m = d.metadata, layout = t.effectiveLayout
        let kind = layout.documentClass
        let paper = ["letterpaper", "legalpaper"].contains(t.paper) ? t.paper : "a4paper"
        let classSize = [10, 11, 12].min(by: { abs(Double($0)-t.fontSize) < abs(Double($1)-t.fontSize) }) ?? 12
        let options = "\(classSize)pt,\(paper)" + (kind.hasChapters ? ",oneside,openany" : "") + (layout.columnCount==2 && kind != .letter ? ",twocolumn" : "")
        let spanish = m.language.hasPrefix("es")
        var lines = ["% Generated by Naberius. Content is escaped; shell escape is disabled.", "\\documentclass[\(options)]{\(kind.rawValue)}"]
        lines += fontSetup(t.font)
        if kind == .letter {lines.append("\\makeatletter\\@ifundefined{c@table}{\\newcounter{table}}{}\\providecommand{\\tablename}{Tabla}\\providecommand{\\fnum@table}{\\tablename~\\thetable}\\makeatother")}
        lines += ["\\usepackage[\(spanish ? "spanish" : "english")]{babel}", "\\usepackage[top=\(layout.marginTopMM ?? t.marginMM)mm,bottom=\(layout.marginBottomMM ?? t.marginMM)mm,left=\(layout.marginLeftMM ?? t.marginMM)mm,right=\(layout.marginRightMM ?? t.marginMM)mm,headheight=16pt]{geometry}", "\\usepackage{graphicx,amsmath,amssymb,tabularx,booktabs,longtable}", "\\usepackage{fancyhdr}", "\\usepackage[unicode,hidelinks]{hyperref}", "\\hypersetup{pdftitle={\(escape(m.title))},pdfauthor={\(escape(m.authors))},pdfkeywords={\(escape(m.keywords))}}"]
        if layout.columnCount==2 {lines.append("\\setlength{\\columnsep}{\(layout.columnSeparationMM)mm}")}
        if kind != .letter {
            lines += ["\\addto\\captions\(spanish ? "spanish" : "english"){\\renewcommand{\\figurename}{\(spanish ? "Figura" : "Figure")}\\renewcommand{\\tablename}{\(spanish ? "Tabla" : "Table")}\\renewcommand{\\contentsname}{\(spanish ? "Índice" : "Contents")}\\renewcommand{\\listfigurename}{\(spanish ? "Lista de figuras" : "List of Figures")}\\renewcommand{\\listtablename}{\(spanish ? "Lista de tablas" : "List of Tables")}}", "\\setcounter{secnumdepth}{\(t.numberedHeadings ? (kind.hasChapters ? 3 : 4) : -1)}"]
        }
        if kind.hasChapters {
            // Semantic object numbers are global and do not reset at each chapter.
            lines += ["\\counterwithout{figure}{chapter}", "\\counterwithout{table}{chapter}", "\\counterwithout{equation}{chapter}"]
        }
        let pageFooter = [bodyText(layout.footer), layout.pageNumbers ? "\\thepage" : ""].filter { !$0.isEmpty }.joined(separator: "\\quad ")
        let pageStyle = "\\fancyhf{}\\fancyhead[L]{\\small \(bodyText(layout.header))}\\fancyfoot[C]{\\small \(pageFooter)}\\renewcommand{\\headrulewidth}{\(layout.header.isEmpty ? "0" : "0.4")pt}"
        lines += ["\\pagestyle{fancy}", pageStyle, "\\fancypagestyle{plain}{\(pageStyle)}", "\\linespread{\(t.lineSpacing)}", "\\setlength{\\parindent}{\(layout.paragraphIndentMM)mm}", "\\setlength{\\parskip}{\(layout.paragraphSpacingPT)pt}"]
        if kind == .letter { lines += ["\\signature{\(escape(m.authors))}", "\\address{\(escape(m.institution))}", "\\date{\(escape(m.date))}"] }
        if d.nodes.contains(where:{$0.kind == .equation}) {lines.append(fitMathDefinition)}
        lines.append("\\begin{document}")
        if t.cover && kind != .letter {
            lines += ["\\begin{titlepage}\\centering\\vspace*{3cm}", "{\\LARGE\\bfseries \(bodyText(m.title))\\par}", "\\vspace{1cm}\(bodyText(m.subtitle))\\par", "\\vfill \(bodyText(m.authors))\\par \(bodyText(m.institution))\\par \(bodyText(m.date))", "\\end{titlepage}"]
        }
        if kind == .letter { lines += ["\\begin{letter}{\(bodyText(layout.recipient))}", "\\opening{\(bodyText(layout.opening))}", "\\thispagestyle{fancy}"] }
        if !m.abstract.isEmpty {
            if kind == .article { lines += ["\\begin{abstract}\(bodyText(m.abstract))\\end{abstract}"] }
            else { lines += [kind.hasChapters ? "\\chapter*{\(spanish ? "Resumen" : "Abstract")}" : "{\\large\\bfseries \(spanish ? "Resumen" : "Abstract")\\par}", bodyText(m.abstract)] }
        }
        lines.append("\\fontsize{\(t.fontSize)}{\(t.fontSize*1.2)}\\selectfont")
        lines.append(body(d,citations:citations,blockOutput:blockOutput))
        if m.bibliography && !citations.bibliography.isEmpty {
            lines.append(kind.hasChapters ? "\\chapter*{Referencias}" : (kind == .letter ? "{\\large\\bfseries Referencias\\par}" : "\\section*{Referencias}"))
            lines += citations.bibliography.map { "\\noindent \(bodyText($0))\\par\\medskip" }
        }
        if kind == .letter { lines += ["\\closing{\(bodyText(layout.closing))}", "\\end{letter}"] }
        lines.append("\\end{document}")
        return lines.joined(separator: "\n")
    }
    static func body(_ d:NabDocument,citations:CitationOutput,omitTitle:Bool=false,blockOutput:((Block,String)->String)?=nil)->String {
        let kind=d.template.effectiveLayout.documentClass
        let index=DocumentIndex(d)
        var lines:[String]=[]
        var activeList: String?
        var inAppendices = false
        for block in d.blocks {
            if omitTitle && (block.style == .title || block.style == .subtitle) {continue}
            let list = block.style == .bullet ? "itemize" : (block.style == .numbered ? "enumerate" : nil)
            if list != activeList {
                if let activeList { lines.append("\\end{\(activeList)}") }
                if let list { lines.append("\\begin{\(list)}") }
                activeList = list
            }
            let text = block.semanticRuns.map { run -> String in
                if let id = run.nodeID, let n = index.nodesByID[id] { return node(n, in: d, index: index, citations: citations) }
                var value = bodyText(run.text)
                if run.bold { value = "\\textbf{\(value)}" }; if run.italic { value = "\\textit{\(value)}" }
                if run.script > 0 { value = "\\textsuperscript{\(value)}" }; if run.script < 0 { value = "\\textsubscript{\(value)}" }
                if let link = run.link, let url = URL(string: link), ["https", "http", "mailto"].contains(url.scheme?.lowercased() ?? "") { value = "\\href{\(escape(link))}{\(value)}" }
                return value
            }.joined()
            if block.style == .appendix && !inAppendices && kind != .letter {
                lines.append("\\appendix");inAppendices=true
            }
            let label = "\\label{b\(block.id.uuidString)}"
            let rendered: String
            if let level = block.style.headingLevel {
                if kind == .letter { rendered = "\\par\\medskip\\phantomsection\(label){\\large\\bfseries \(text)\\par}" }
                else {
                    let commands = kind.hasChapters ? ["chapter", "section", "subsection", "subsubsection"] : ["section", "subsection", "subsubsection", "paragraph"]
                    rendered = "\\\(commands[level-1]){\(text)}\(label)"
                }
            } else {
                rendered = switch block.style {
                case .title: "{\\LARGE\\bfseries \(text)\\par}"
                case .subtitle: "{\\large \(text)\\par}"
                case .quote: "\\begin{quote}\(text)\\end{quote}"
                case .bullet, .numbered: "\\item \(text)"
                case .caption: "{\\small \(text)\\par}"
                case .pageBreak: "\\newpage"
                default: text
                }
            }
            lines.append((blockOutput?(block,rendered) ?? rendered)+"\n")
        }
        if let activeList { lines.append("\\end{\(activeList)}") }
        return lines.joined(separator:"\n")
    }
    // TeX measures the active column even when an editorial class controls the layout.
    static let fitMathDefinition = #"""
    \newsavebox{\NaberiusMathBox}
    \newdimen\NaberiusMathWidth
    \providecommand{\NaberiusEquationID}{preview}
    \providecommand{\NaberiusFitMath}[3]{%
      \begingroup
      \NaberiusMathWidth=\linewidth
      \ifx#1\textstyle
        \ifdim\parindent>0pt \advance\NaberiusMathWidth by -\parindent\fi
        \advance\NaberiusMathWidth by -2\mathsurround
        \advance\NaberiusMathWidth by -1pt
      \fi
      \ifnum#2=1\relax
        \sbox{\NaberiusMathBox}{\normalfont(\theequation)\quad}%
        \advance\NaberiusMathWidth by -2\wd\NaberiusMathBox
      \fi
      \ifdim\NaberiusMathWidth<1pt \NaberiusMathWidth=1pt\fi
      \sbox{\NaberiusMathBox}{\mathsurround=0pt$#1#3$}%
      \typeout{NABERIUS-MATH:\NaberiusEquationID:\the\wd\NaberiusMathBox:\the\NaberiusMathWidth}%
      \ifdim\wd\NaberiusMathBox>\NaberiusMathWidth
        \resizebox{\NaberiusMathWidth}{!}{\usebox{\NaberiusMathBox}}%
      \else
        #3%
      \fi
      \endgroup
    }
    """#
    private static func node(_ n: AcademicNode, in d: NabDocument, index: DocumentIndex, citations: CitationOutput) -> String {
        let label = "\\label{n\(n.id.uuidString)}"
        let note = [n.note,n.source.isEmpty ? "" : "Fuente: "+n.source].filter{!$0.isEmpty}.map(escape).joined(separator:"\\par ")
        switch n.kind {
        case .figure:
            guard let assetID = n.assetID, let asset = index.assetsByID[assetID] else { return "[Imagen no encontrada]" }
            let file = asset.id.uuidString+"."+assetExtension(asset)
            let alignment = n.alignment == "left" ? "\\raggedright" : (n.alignment == "right" ? "\\raggedleft" : "\\centering")
            let content = "\\includegraphics[width=\(min(n.width/520,1))\\linewidth]{assets/\(file)}"
            if d.template.effectiveLayout.documentClass == .letter {
                return "\\par\\medskip\\phantomsection\(label){\(alignment)\(content)\\par\\small Figura \(index.number(of:n.id) ?? 0). \(bodyText(n.caption))\\par\(note)\\par}"
            }
            return "\\begin{figure}[htbp]\(alignment)\n\(content)\n\\caption{\(bodyText(n.caption))}\(label)\n{\\small \(note)}\n\\end{figure}"
        case .table: return table(n,in:d,index:index)
        case .equation:
            let style=n.inline ? "\\textstyle" : "\\displaystyle"
            let numbered=n.numbered && !n.inline ? 1 : 0
            let eq="{\\def\\NaberiusEquationID{\(n.id.uuidString)}\\NaberiusFitMath{\(style)}{\(numbered)}{\(equation(n.math))}}"
            if n.inline { return "$\(eq)$" }
            return n.numbered ? "\\begin{equation}\(eq)\(label)\\end{equation}" : "\\[\(eq)\\]"
        case .citation:
            if let package=d.template.package {return package.citation(n,in:d)}
            return escape(citations.citations[n.id] ?? "[Referencia no encontrada]")
        case .crossReference:
            guard let target = n.targetID else { return "[Destino no encontrado]" }
            if index.heading(for:target) != nil { return "\\hyperref[b\(target.uuidString)]{\(escape(index.crossReference(target)))}" }
            guard index.number(of:target) != nil else { return "[Destino no encontrado]" }
            return "\\hyperref[n\(target.uuidString)]{\(escape(index.crossReference(target)))}"
        case .footnote: return "\\footnote{\(escape(n.note))}"
        case .contents: return d.template.effectiveLayout.documentClass == .letter ? "" : "\\tableofcontents"
        case .figureList,.tableList: return elementList(n.kind,in:d,index:index)
        case .separator: return "\\par\\medskip\\noindent\\rule{\\linewidth}{0.4pt}\\par\\medskip"
        }
    }
    private static func elementList(_ kind:NodeKind,in document:NabDocument,index:DocumentIndex)->String {
        let figures=kind == .figureList
        let command=figures ? "listoffigures" : "listoftables"
        let spanish=document.metadata.language.hasPrefix("es")
        let title=figures ? (spanish ? "Lista de figuras" : "List of Figures") : (spanish ? "Lista de tablas" : "List of Tables")
        let entries=index.orderedNodes.filter{$0.kind == (figures ? .figure : .table)}.map {node in
            let target="n"+node.id.uuidString
            return "\\noindent\\hyperref[\(target)]{\(index.number(of:node.id) ?? 0). \(bodyText(node.caption))}\\nobreak\\dotfill\\pageref{\(target)}\\par"
        }.joined(separator:"\n")
        let fallback="\\par\\medskip{\\large\\bfseries \(title)\\par}\n"+entries
        // Some journal classes and letter omit these commands. Keep a semantic fallback
        // with real page references rather than dropping the requested list.
        if document.template.effectiveLayout.documentClass == .letter && document.template.package==nil {return fallback}
        return "\\makeatletter\\@ifundefined{\(command)}{\(fallback)}{\\\(command)}\\makeatother"
    }
    private static func tableCell(_ value:String)->String {
        value.split(separator:" ",omittingEmptySubsequences:false).map {word in
            let chars=Array(word)
            if chars.count>40 {
                return stride(from:0,to:chars.count,by:24).map {start in bodyText(String(chars[start..<min(start+24,chars.count)]))}.joined(separator:"\\allowbreak{}")
            }
            return bodyText(String(word))
        }.joined(separator:" ").replacingOccurrences(of:"\n",with:"\\newline{}")
    }
    private static func table(_ n:AcademicNode,in d:NabDocument,index:DocumentIndex)->String {
        let columns=max(1,n.rows.first?.count ?? 1),grid=n.tableStyle=="Cuadrícula",academic=n.tableStyle=="Académico"
        let multipage=n.rows.count>12 || n.rows.flatMap{$0}.reduce(0){$0+$1.count}>1200
        let label="\\label{n\(n.id.uuidString)}"
        let notes=[n.note,n.source.isEmpty ? "" : "Fuente: "+n.source].filter{!$0.isEmpty}.map(bodyText).joined(separator:"\\par ")
        let column=multipage ? ">{\\raggedright\\arraybackslash\\hspace{0pt}}p{\\dimexpr(\\linewidth-\(2*columns)\\tabcolsep-\(grid ? columns+1 : 0)\\arrayrulewidth)/\(columns)\\relax}" : ">{\\raggedright\\arraybackslash}X"
        let spec=grid ? "|"+Array(repeating:column,count:columns).joined(separator:"|")+"|" : String(repeating:column,count:columns)
        func row(_ values:[String],header:Bool)->String {
            values.map{header ? "\\textbf{\(tableCell($0))}" : tableCell($0)}.joined(separator:" & ")+" \\\\"+(grid ? " \\hline" : "")
        }
        let top=grid ? "\\hline" : (academic ? "\\toprule" : "")
        let middle=academic && n.header ? "\\midrule" : ""
        let bottom=academic ? "\\bottomrule" : ""
        if multipage {
            let head=n.header ? row(n.rows[0],header:true)+middle : ""
            let body=(n.header ? Array(n.rows.dropFirst()) : n.rows).map{row($0,header:false)}.joined(separator:"\n")
            let continuation=d.metadata.language.hasPrefix("es") ? "continuación" : "continued"
            let longTable="\\begin{longtable}{\(spec)}\n\\caption{\(bodyText(n.caption))}\(label)\\\\\n\(top)\n\(head)\n\\endfirsthead\n\\multicolumn{\(columns)}{l}{\\small \\tablename~\\thetable~(\(continuation))}\\\\\n\(top)\n\(head)\n\\endhead\n\(bottom)\\endfoot\n\(bottom)\\endlastfoot\n\(body)\n\\end{longtable}\n{\\small \(notes)\\par}"
            guard d.template.package != nil || d.template.effectiveLayout.columnCount==2 else{return longTable}
            // Longtable cannot run in two columns. Preserve the class layout and split
            // large tables into bounded full-width floats with repeated column headings.
            let values=n.header ? Array(n.rows.dropFirst()) : n.rows
            let floatSpec=grid ? "|"+Array(repeating:">{\\raggedright\\arraybackslash}X",count:columns).joined(separator:"|")+"|" : String(repeating:">{\\raggedright\\arraybackslash}X",count:columns)
            let parts=stride(from:0,to:values.count,by:12).enumerated().map {part,start in
                let body=values[start..<min(start+12,values.count)].map{row($0,header:false)}.joined(separator:"\n")
                let caption=bodyText(n.caption)+(part==0 ? "" : " ("+continuation+")")
                let counter=part==0 ? "" : "\\addtocounter{table}{-1}"
                let captionCommand=part==0 ? "\\caption{\(caption)}" : "\\begingroup\\renewcommand{\\addcontentsline}[3]{}\\caption{\(caption)}\\endgroup"
                return "\\begin{table*}[tp]\\centering\(counter)\(captionCommand)\(part==0 ? label : "")\n\\begin{tabularx}{\\linewidth}{\(floatSpec)}\(top)\n\(head)\n\(body)\n\(bottom)\\end{tabularx}\\par{\\small \(notes)}\\end{table*}"
            }.joined(separator:"\n")
            return "\\makeatletter\n\\if@twocolumn\n\(parts)\n\\else\n\(longTable)\n\\fi\n\\makeatother"
        }
        let rows=n.rows.enumerated().map{index,values in row(values,header:n.header && index==0)+(index==0 ? middle : "")}.joined(separator:"\n")
        let content="\\begin{tabularx}{\\linewidth}{\(spec)}\(top)\n\(rows)\n\(bottom)\\end{tabularx}"
        if d.template.effectiveLayout.documentClass == .letter {
            return "\\par\\medskip\\phantomsection\(label){\\small Tabla \(index.number(of:n.id) ?? 0). \(bodyText(n.caption))\\par}\n\(content)\\par{\\small \(notes)}"
        }
        return "\\begin{table}[htbp]\\centering\\caption{\(bodyText(n.caption))}\(label)\n\(content)\\par{\\small \(notes)}\\end{table}"
    }
    public static func assetExtension(_ a: Asset) -> String { a.mediaType == "image/png" ? "png" : (a.mediaType == "image/jpeg" ? "jpg" : "pdf") }
    public static func writeFonts(at url: URL) throws {
        let target = url.appendingPathComponent("fonts")
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        for file in DocumentTypography.fontFiles + ["GUST-FONT-LICENSE.TXT", "README-Latin-Modern.TXT", "MANIFEST-Latin-Modern.TXT"] {
            try Data(contentsOf: DocumentTypography.fontURL(file)).write(to: target.appendingPathComponent(file), options: .atomic)
        }
    }
    @discardableResult public static func writeProject(_ d: NabDocument, at url: URL) throws -> URL {
        try writeProject(d,at:url,synchronized:false).main
    }
    static func writeProject(_ d:NabDocument,at url:URL,synchronized:Bool)throws->(main:URL,sources:[UUID:URL]) {
        try NabArchive.validate(d)
        let fm = FileManager.default; try fm.createDirectory(at:url,withIntermediateDirectories:true)
        let main=try d.template.package?.materialize(at:url) ?? url.appendingPathComponent("main.tex")
        let working=main.deletingLastPathComponent()
        let assets = working.appendingPathComponent("assets"); try fm.createDirectory(at:assets,withIntermediateDirectories:true)
        if d.template.package==nil {try writeFonts(at:working)}
        let cites = try Bibliography.render(d)
        var blocks:[UUID:String]=[:]
        let folder="naberius-source-"+UUID().uuidString
        let blockOutput:((Block,String)->String)?=synchronized ? {block,content in
            blocks[block.id]=content
            return "\\input{\(folder)/\(block.id.uuidString).tex}"
        } : nil
        let generated=renderedSource(d,citations:cites,blockOutput:blockOutput)
        var sources:[UUID:URL]=[:]
        if synchronized {
            let directory=working.appendingPathComponent(folder)
            try fm.createDirectory(at:directory,withIntermediateDirectories:true)
            for (id,content) in blocks {
                let file=directory.appendingPathComponent(id.uuidString+".tex")
                try (content+"\n\n").write(to:file,atomically:true,encoding:.utf8)
                sources[id]=file
            }
        }
        try generated.write(to:main,atomically:true,encoding:.utf8)
        try Bibliography.cslJSON(d.references).write(to:url.appendingPathComponent("references.json"),options:.atomic)
        try Bibliography.bibTeX(d.references).write(to:url.appendingPathComponent("references.bib"),atomically:true,encoding:.utf8)
        if let package=d.template.package {try package.bibliography(d.references).write(to:working.appendingPathComponent("naberius-references.bib"),atomically:true,encoding:.utf8)}
        for a in d.assets { try a.data.write(to:assets.appendingPathComponent(a.id.uuidString+"."+assetExtension(a)),options:.atomic) }
        let instructions:String
        if let package=d.template.package {
            let relative=String(main.path.dropFirst(url.path.count)).trimmingCharacters(in:CharacterSet(charactersIn:"/"))
            instructions="""
            Proyecto editorial generado por Naberius.
            Entrada generada: \(relative)
            Entrada original: \(package.plan.mainFile)
            Clase: \(package.plan.documentClass) [\(package.plan.options.joined(separator:", "))]
            Bibliografía: \(package.plan.bibliographyBackend). naberius-references.bib contiene los datos del documento.
            Ejecutar desde la carpeta de la entrada. Tectonic resuelve BibTeX automáticamente; un flujo TeX Live debe ejecutar LaTeX, BibTeX y LaTeX dos veces.
            Los archivos originales se conservan en \(package.originalDirectoryName)/ y los recursos editoriales mantienen sus rutas. El PDF de referencia no es el PDF generado.
            La clase controla fuentes, márgenes y estilos. No activar shell-escape. Las licencias del paquete original pertenecen a sus titulares.
            """
        } else {instructions="Compilar main.tex con XeLaTeX o Tectonic. Citas y bibliografía se resuelven con CSL antes de exportar. No se requiere shell-escape.\n"}
        try instructions.write(to:url.appendingPathComponent("README.txt"),atomically:true,encoding:.utf8)
        return (main,sources)
    }
}

public struct CompositionFailure:LocalizedError,Sendable {
    public let summary:String
    public let log:String
    public let engine:URL
    public var diagnostics:[ReviewDiagnostic]=[]
    public enum Reason:Equatable,Sendable {case typesetting,timeout}
    public var reason:Reason = .typesetting
    public var errorDescription:String? {summary}
    public var canPrepareResources:Bool {reason == .typesetting && Composer.needsResources(log:log)}
}
public struct Compilation: Sendable {
    public let pdf: URL
    public let log: String
    public let engine: URL
    public let completedAt: Date
    public let elapsed: TimeInterval
    public var equationWidths:[UUID:EquationWidth]=[:]
    public var synchronization:PDFSynchronization?=nil
    public var diagnostics:[ReviewDiagnostic]=[]
}
public enum Composer {
    public static func detectedEngine(custom: String = "") -> URL? {
        let candidates=enginePaths(custom:custom,environment:ProcessInfo.processInfo.environment,
                                   home:FileManager.default.homeDirectoryForCurrentUser)
        return candidates.first { FileManager.default.isExecutableFile(atPath:$0) }.map { URL(fileURLWithPath:$0) }
    }
    static func enginePaths(custom:String,environment:[String:String],home:URL)->[String] {
        let runtime=home.appendingPathComponent(".cache/codex-runtimes/codex-primary-runtime/dependencies/native/tectonic/tectonic").path
        let candidates=[custom,TectonicRuntime.bundledURL?.path ?? "",environment["CODEX_TECTONIC_PATH"] ?? "",
                        "/opt/homebrew/bin/tectonic","/usr/local/bin/tectonic",
                        runtime,"/Applications/ChatGPT.app/Contents/Resources/tectonic/tectonic"]
        let path=(environment["PATH"] ?? "").split(separator:":").map {String($0)+"/tectonic"}
        return (candidates+path).filter {($0 as NSString).isAbsolutePath}
    }
    @concurrent public static func compile(_ d: NabDocument, engine: URL, allowNetwork: Bool = false, cacheDirectory:URL?=nil) async throws -> Compilation {
        try Task.checkCancellation()
        _=try await TectonicRuntime.inspect(engine)
        let work = FileManager.default.temporaryDirectory.appendingPathComponent("Naberius-"+UUID().uuidString)
        do {
            let project=try LaTeX.writeProject(d,at:work,synchronized:true)
            let main=project.main
            if let package=d.template.package,package.plan.requiredEngine != "tectonic" || package.plan.bibliographyBackend=="biber" {throw NabError.invalid(L10n.text("El paquete requiere LuaLaTeX o Biber, que no están disponibles con este motor. Sus archivos y configuración se conservan."))}
            do {
                var result=try await run(engine:engine,work:main.deletingLastPathComponent(),allowNetwork:allowNetwork,isolationRoot:work,synchronized:true,sources:project.sources,cacheDirectory:cacheDirectory)
                result.synchronization=PDFSynchronization(documentID:d.id,pdf:result.pdf,sources:project.sources)
                result.equationWidths=EquationWidth.read(log:result.log,allowed:Set(d.nodes.filter{$0.kind == .equation}.map(\.id)))
                result.diagnostics=CompositionDiagnostics.parse(log:result.log,sources:project.sources,workingDirectory:main.deletingLastPathComponent())
                return result
            } catch var failure as CompositionFailure {
                if failure.diagnostics.isEmpty {failure.diagnostics=CompositionDiagnostics.parse(log:failure.log,sources:project.sources,workingDirectory:main.deletingLastPathComponent())}
                throw failure
            }
        } catch {try? FileManager.default.removeItem(at:work);throw error}
    }
    /// Prepares common mathematical glyphs using this template's own fonts.
    /// A separate copy keeps probe equations out of the user's document and PDF.
    @concurrent public static func prepareResources(_ document:NabDocument,engine:URL,cacheDirectory:URL?=nil)async throws {
        let current=try await compile(document,engine:engine,allowNetwork:true,cacheDirectory:cacheDirectory)
        await discard(current)
        try Task.checkCancellation()
        var probe=document
        probe.blocks=[Block()]
        probe.cursor=Cursor(location:0,length:0)
        probe.nodes=[]
        probe.metadata.abstract=""
        var root=MathTerm(kind:.root)
        root.children=[MathTerm("α + β")]
        var fraction=MathTerm(kind:.fraction)
        fraction.children=[root,MathTerm("π")]
        var integral=MathTerm(kind:.integral)
        integral.children=[fraction,MathTerm("x"),MathTerm("0"),MathTerm("∞")]
        var matrix=try MathTerm(kind:.matrix).resizedGrid(rows:3,columns:3)
        matrix.children[0]=fraction
        var symbols=MathTerm(kind:.aligned)
        symbols.children=[MathTerm("α ≤ β"),MathTerm("∈ ℝ"),MathTerm("∂ ≠ ∇"),MathTerm("× ∞")]
        for term in [root,fraction,integral,MathTerm(kind:.sum),matrix,symbols] {
            var equation=AcademicNode(.equation)
            equation.math.root=term
            probe.insert(equation)
        }
        probe.schemaVersion=max(probe.schemaVersion,probe.minimumSchemaVersion)
        let result=try await compile(probe,engine:engine,allowNetwork:true,cacheDirectory:cacheDirectory)
        await discard(result)
        try Task.checkCancellation()
        var preview=MathExpression()
        preview.root=matrix
        let rendered=try await compileMath(preview,engine:engine,allowNetwork:true,cacheDirectory:cacheDirectory)
        await discard(rendered)
    }

    @concurrent public static func discard(_ result:Compilation)async {
        let temporary=FileManager.default.temporaryDirectory.standardizedFileURL
        var directory=result.pdf.deletingLastPathComponent().standardizedFileURL
        while directory.path.hasPrefix(temporary.path+"/") {
            if directory.deletingLastPathComponent()==temporary,directory.lastPathComponent.hasPrefix("Naberius-") {
                try? FileManager.default.removeItem(at:directory);return
            }
            directory=directory.deletingLastPathComponent()
        }
    }
    @concurrent public static func compileMath(_ math: MathExpression, engine: URL, allowNetwork: Bool = false, cacheDirectory:URL?=nil) async throws -> Compilation {
        try math.structure?.validate()
        _=try await TectonicRuntime.inspect(engine)
        let work = FileManager.default.temporaryDirectory.appendingPathComponent("Naberius-Math-"+UUID().uuidString)
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        do {
            try LaTeX.writeFonts(at:work)
            let source = (["\\documentclass[12pt]{article}"] + LaTeX.fontSetup(DocumentTypography.defaultFont) + [
                "\\usepackage{graphicx,amsmath,amssymb}", LaTeX.fitMathDefinition, "\\pagestyle{empty}",
                "\\begin{document}", "\\[\\NaberiusFitMath{\\displaystyle}{0}{"+LaTeX.equation(math)+"}\\]", "\\end{document}"
            ]).joined(separator:"\n")
            try source.write(to:work.appendingPathComponent("main.tex"),atomically:true,encoding:.utf8)
            return try await run(engine:engine,work:work,allowNetwork:allowNetwork,isolationRoot:work,cacheDirectory:cacheDirectory)
        } catch {
            try? FileManager.default.removeItem(at:work)
            throw error
        }
    }
    static func needsResources(log:String)->Bool {
        if log.contains("this bundle isn't cached") {return true}
        // An editorial class absent from its ZIP must be supplied by its owner.
        if log.range(of:#"File [`']([^`']+\.cls)' not found"#,options:.regularExpression) != nil {return false}
        return log.localizedCaseInsensitiveContains("not in cache") ||
            log.contains("only-cached") ||
            log.contains("not loadable: Metric") ||
            log.contains("Could not locate a virtual/physical font for TFM") ||
            (log.contains("LaTeX Error: File") && log.contains("not found"))
    }
    static func failureSummary(log:String,allowNetwork:Bool)->String {
        if let expression=try? NSRegularExpression(pattern:#"File [`']([^`']+\.cls)' not found"#),let match=expression.firstMatch(in:log,range:NSRange(log.startIndex...,in:log)) {
            return L10n.format("No está disponible la clase %@. Añade sus archivos desde Configuración → Plantillas → Añadir recursos, o crea una variante libre. El documento y el paquete se conservan.",(log as NSString).substring(with:match.range(at:1)))
        }
        if !allowNetwork,
           let expression=try? NSRegularExpression(pattern:#"Could not locate a virtual/physical font for TFM "([a-zA-Z0-9_.-]{1,100})""#),
           let match=expression.firstMatch(in:log,range:NSRange(log.startIndex...,in:log)) {
            let font=(log as NSString).substring(with:match.range(at:1))
            return L10n.format("Faltan fuentes de LaTeX en la caché local (%@). En Configuración → Composición, pulsa «Preparar recursos…» para preparar la fuente de la plantilla.",font)
        }
        let missingCache=log.contains("this bundle isn't cached") || log.lowercased().contains("not in cache") || log.contains("only-cached") || (!allowNetwork && (log.contains("not loadable: Metric") || log.contains("Could not locate a virtual/physical font for TFM") || log.contains("not found") && log.contains("LaTeX Error: File")))
        return missingCache ? L10n.text("Faltan paquetes o fuentes de LaTeX en la caché local. Prepáralos desde Configuración → Composición con «Preparar recursos…». Puedes seguir escribiendo y guardando.") : L10n.text("LaTeX no pudo componer este PDF. Puedes seguir escribiendo y guardando; revisa los detalles de composición.")
    }
    @concurrent static func run(engine: URL, work: URL, allowNetwork: Bool,isolationRoot:URL?=nil,synchronized:Bool=false,sources:[UUID:URL]=[:],timeLimit:TimeInterval?=nil,cacheDirectory:URL?=nil) async throws -> Compilation {
        try Task.checkCancellation()
        let engineURL=TectonicRuntime.physicalURL(engine)
        let started = Date()
        try FileManager.default.createDirectory(at:cacheDirectory ?? TectonicRuntime.cacheDirectory,withIntermediateDirectories:true)
        let logURL = work.appendingPathComponent("composition.log")
        FileManager.default.createFile(atPath:logURL.path,contents:nil)
        let handle = try FileHandle(forWritingTo:logURL); defer { try? handle.close() }
        let p = Process(); p.executableURL = engineURL; p.currentDirectoryURL = work
        p.arguments = ["-X","compile","--untrusted","--keep-logs","--outdir",work.path] + (synchronized ? ["--synctex"] : []) + (allowNetwork ? [] : ["--only-cached"]) + [work.appendingPathComponent("main.tex").path]
        if let isolationRoot {
            guard FileManager.default.isExecutableFile(atPath:"/usr/bin/sandbox-exec") else {throw NabError.invalid(L10n.text("No se pudo aislar el compilador de la plantilla. El paquete se conserva sin ejecutar."))}
            p.executableURL=URL(fileURLWithPath:"/usr/bin/sandbox-exec")
            let profile=TemplateSandbox.profile(engine:engineURL,root:isolationRoot,allowNetwork:allowNetwork,cacheDirectory:cacheDirectory ?? TectonicRuntime.cacheDirectory)
            try profile.write(to:isolationRoot.appendingPathComponent("compiler.sb"),atomically:true,encoding:.utf8)
            p.arguments=["-p",profile,engineURL.path]+(p.arguments ?? [])
        }
        let temporary=isolationRoot?.appendingPathComponent("engine-temporary") ?? work
        try FileManager.default.createDirectory(at:temporary,withIntermediateDirectories:true)
        let env=TectonicRuntime.environment(temporary:temporary,cache:cacheDirectory)
        p.environment = env
        p.standardOutput = handle; p.standardError = handle
        return try await withTaskCancellationHandler {
            try p.run()
            let limit=timeLimit ?? (allowNetwork ? 900 : 90)
            let clock=ContinuousClock(),deadline=clock.now.advanced(by:.seconds(max(0,limit)))
            do {
                while p.isRunning {
                    try Task.checkCancellation()
                    if clock.now>=deadline {
                        p.terminate();p.waitUntilExit()
                        let log=readCompositionLog(output:logURL,work:work)
                        let summary=L10n.format("LaTeX agotó el tiempo de composición (%@ s). El documento y el último PDF válido se conservan. Revisa los detalles y vuelve a componer.",Int(limit))
                        let timeout=ReviewDiagnostic(id:"tex-timeout",severity:.error,title:L10n.text("Tiempo de composición agotado"),detail:summary)
                        let findings=[timeout]+CompositionDiagnostics.parse(log:log,sources:sources,workingDirectory:work)
                        throw CompositionFailure(summary:summary,log:String(log.suffix(40000)),engine:engine,diagnostics:findings,reason:.timeout)
                    }
                    try await Task.sleep(for:.milliseconds(100))
                }
                try Task.checkCancellation()
            } catch {
                if p.isRunning {p.terminate()}
                p.waitUntilExit()
                throw error
            }
            let log=readCompositionLog(output:logURL,work:work)
            let pdf = work.appendingPathComponent("main.pdf")
            guard p.terminationStatus == 0, FileManager.default.fileExists(atPath:pdf.path) else { throw CompositionFailure(summary:failureSummary(log:log,allowNetwork:allowNetwork),log:String(log.suffix(40000)),engine:engine,diagnostics:CompositionDiagnostics.parse(log:log,sources:sources,workingDirectory:work)) }
            return Compilation(pdf:pdf,log:log,engine:engine,completedAt:Date(),elapsed:Date().timeIntervalSince(started))
        } onCancel: { if p.isRunning { p.terminate() } }
    }
    private static func readCompositionLog(output:URL,work:URL)->String {
        ((try? String(contentsOf:output,encoding:.utf8)) ?? "")+"\n"+((try? String(contentsOf:work.appendingPathComponent("main.log"),encoding:.utf8)) ?? "")
    }

}
