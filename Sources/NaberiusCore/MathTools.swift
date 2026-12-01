import Foundation

public enum MathToolCategory:String,CaseIterable,Sendable {
    case greek,operators,relations,sets,arrows,recipes
    public var label:String {switch self {
    case .greek:L10n.text("Letras griegas");case .operators:L10n.text("Operadores");case .relations:L10n.text("Relaciones");case .sets:L10n.text("Conjuntos");case .arrows:L10n.text("Flechas");case .recipes:L10n.text("Fragmentos")
    }}
}
public struct MathTool:Identifiable,Sendable {
    public let id:String
    public let name:String
    public let category:MathToolCategory
    public let symbol:String?
    public let keywords:String
    public var preview:String {
        if let symbol {return symbol}
        switch id {case "fraction-root":return "√x/2";case "fraction-power":return "(x/2)²";case "sum-fraction":return "Σ x/2";case "integral-root":return "∫√x";case "identity-2":return "I₂";default:return "I₃"}
    }
    public var detail:String {symbol == nil ? L10n.text("Usa la parte activa dentro del fragmento; las matrices sustituyen esa parte.") : L10n.text("Inserta el símbolo en la parte activa.")}
    public func applying(to root:MathTerm,at path:[Int])throws->MathToolInsertion {
        try root.validate()
        guard let selected=root.term(at:path) else{throw NabError.invalid(L10n.text("La parte seleccionada ya no está disponible."))}
        var replacement=selected,selection=path
        if let symbol {
            if selected.kind == .text {replacement.text += symbol}
            else {replacement=MathTerm(kind:.sequence);replacement.children=[selected,MathTerm(symbol)];selection += [1]}
        } else {
            switch id {
            case "fraction-root":
                replacement=MathTerm(kind:.fraction);replacement.children[0]=selected.wrapped(in:.root)
                selection += [0,0]
            case "fraction-power":
                replacement=MathTerm(kind:.power);replacement.children[0]=selected.wrapped(in:.fraction)
                selection += [0,0]
            case "sum-fraction":
                replacement=MathTerm(kind:.sum);replacement.children[0]=selected.wrapped(in:.fraction)
                selection += [0,0]
            case "integral-root":
                replacement=MathTerm(kind:.integral);replacement.children[0]=selected.wrapped(in:.root)
                selection += [0,0]
            case "identity-2","identity-3":
                let size=id=="identity-2" ? 2 : 3
                replacement=try MathTerm(kind:.matrix).resizedGrid(rows:size,columns:size)
                replacement.children=(0..<size*size).map{MathTerm($0/size==$0%size ? "1" : "0")}
                selection += [0]
            default:throw NabError.invalid(L10n.text("El fragmento seleccionado no está disponible."))
            }
        }
        return MathToolInsertion(root:try root.replacing(at:path,with:replacement),selection:selection)
    }
}
public struct MathToolInsertion:Sendable {public let root:MathTerm;public let selection:[Int]}
public enum MathTools {
    public static let all:[MathTool] = {
        let groups:[(MathToolCategory,[(String,String,String)])]=[
            (.greek,[("α",L10n.text("Alfa"),"alpha"),("β",L10n.text("Beta"),"beta"),("γ",L10n.text("Gamma"),"gamma"),("δ",L10n.text("Delta"),"delta"),("ε",L10n.text("Épsilon"),"epsilon"),("ζ",L10n.text("Zeta"),"zeta"),("η",L10n.text("Eta"),"eta"),("θ",L10n.text("Theta"),"theta teta"),("ι",L10n.text("Iota"),"iota"),("κ",L10n.text("Kappa"),"kappa"),("λ",L10n.text("Lambda"),"lambda"),("μ",L10n.text("Mu"),"mu"),("ν",L10n.text("Nu"),"nu"),("ξ",L10n.text("Xi"),"xi"),("π",L10n.text("Pi"),"pi"),("ρ",L10n.text("Rho"),"rho"),("σ",L10n.text("Sigma"),"sigma"),("τ",L10n.text("Tau"),"tau"),("υ",L10n.text("Ípsilon"),"upsilon"),("φ",L10n.text("Phi"),"phi fi"),("χ",L10n.text("Chi"),"chi ji"),("ψ",L10n.text("Psi"),"psi"),("ω",L10n.text("Omega"),"omega"),("Γ",L10n.text("Gamma mayúscula"),"Gamma"),("Δ",L10n.text("Delta mayúscula"),"Delta"),("Θ",L10n.text("Theta mayúscula"),"Theta"),("Λ",L10n.text("Lambda mayúscula"),"Lambda"),("Ξ",L10n.text("Xi mayúscula"),"Xi"),("Π",L10n.text("Pi mayúscula"),"Pi"),("Σ",L10n.text("Sigma mayúscula"),"Sigma"),("Φ",L10n.text("Phi mayúscula"),"Phi"),("Ψ",L10n.text("Psi mayúscula"),"Psi"),("Ω",L10n.text("Omega mayúscula"),"Omega")]),
            (.operators,[("∞",L10n.text("Infinito"),"infty"),("×",L10n.text("Multiplicación"),"times producto"),("÷",L10n.text("División"),"div"),("±",L10n.text("Más o menos"),"pm"),("·",L10n.text("Producto escalar"),"cdot punto"),("∂",L10n.text("Derivada parcial"),"partial"),("∇",L10n.text("Nabla"),"nabla gradiente"),("∑",L10n.text("Sumatoria"),"sum"),("∫",L10n.text("Integral"),"int")]),
            (.relations,[("≤",L10n.text("Menor o igual"),"leq"),("≥",L10n.text("Mayor o igual"),"geq"),("≠",L10n.text("Distinto"),"neq desigual"),("≈",L10n.text("Aproximadamente igual"),"approx"),("≡",L10n.text("Equivalente"),"equiv"),("⊥",L10n.text("Perpendicular"),"perp"),("∥",L10n.text("Paralelo"),"parallel")]),
            (.sets,[("∈",L10n.text("Pertenece"),"in"),("∉",L10n.text("No pertenece"),"notin"),("∪",L10n.text("Unión"),"cup"),("∩",L10n.text("Intersección"),"cap"),("⊂",L10n.text("Subconjunto"),"subset"),("⊆",L10n.text("Subconjunto o igual"),"subseteq"),("∅",L10n.text("Conjunto vacío"),"emptyset"),("∀",L10n.text("Para todo"),"forall universal"),("∃",L10n.text("Existe"),"exists"),("ℝ",L10n.text("Números reales"),"mathbb R"),("ℕ",L10n.text("Números naturales"),"mathbb N"),("ℤ",L10n.text("Números enteros"),"mathbb Z"),("ℚ",L10n.text("Números racionales"),"mathbb Q"),("ℂ",L10n.text("Números complejos"),"mathbb C")]),
            (.arrows,[("→",L10n.text("Flecha derecha"),"rightarrow"),("←",L10n.text("Flecha izquierda"),"leftarrow"),("↔",L10n.text("Flecha doble"),"leftrightarrow"),("⇒",L10n.text("Implica"),"Rightarrow"),("⇔",L10n.text("Si y solo si"),"Leftrightarrow")])
        ]
        var tools=groups.flatMap{category,values in values.map{symbol,name,keywords in MathTool(id:"symbol-"+symbol,name:name,category:category,symbol:symbol,keywords:keywords)}}
        for (id,name,keywords) in [("fraction-root",L10n.text("Fracción con raíz"),"frac sqrt numerador denominador"),("fraction-power",L10n.text("Potencia de una fracción"),"frac exponente power"),("sum-fraction",L10n.text("Suma de fracciones"),"sum sumatoria limites"),("integral-root",L10n.text("Integral con raíz"),"int sqrt limites"),("identity-2",L10n.text("Matriz identidad 2 × 2"),"matrix diagonal"),("identity-3",L10n.text("Matriz identidad 3 × 3"),"matrix diagonal")] {
            tools.append(MathTool(id:id,name:name,category:.recipes,symbol:nil,keywords:keywords))
        }
        return tools
    }()
    public static func tool(_ id:String)->MathTool? {all.first{$0.id==id}}
    public static func search(_ query:String,category:MathToolCategory?=nil)->[MathTool] {
        let tokens=normalized(query).split(whereSeparator:{$0.isWhitespace})
        return all.filter{tool in
            guard category==nil || tool.category==category else{return false}
            let haystack=normalized(tool.name+" "+tool.keywords+" "+(tool.symbol ?? ""))
            return tokens.allSatisfy{haystack.contains($0)}
        }
    }
    private static func normalized(_ value:String)->String {value.replacingOccurrences(of:"\\",with:"").folding(options:[.caseInsensitive,.diacriticInsensitive],locale:Locale(identifier:"es_ES"))}
}
