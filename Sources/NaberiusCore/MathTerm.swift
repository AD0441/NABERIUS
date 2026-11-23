import Foundation

public enum MathKind:String,Codable,CaseIterable,Sendable {
    case text,sequence,fraction,root,power,subscripted,sum,integral,matrix,aligned
    public var label:String {switch self {
    case .text:L10n.text("Símbolos / texto");case .sequence:L10n.text("Expresión")
    case .fraction:L10n.text("Fracción");case .root:L10n.text("Raíz");case .power:L10n.text("Exponente")
    case .subscripted:L10n.text("Subíndice");case .sum:L10n.text("Sumatoria");case .integral:L10n.text("Integral");case .matrix:L10n.text("Matriz");case .aligned:L10n.text("Líneas alineadas")
    }}
}

/// Visual mathematical structure. Text leaves are data, never executable TeX.
public struct MathTerm:Codable,Equatable,Hashable,Sendable {
    public static let maximumDepth=16
    public static let maximumTerms=1024
    public static let maximumMatrixDimension=10
    public var kind:MathKind
    public var text:String
    public var children:[MathTerm]
    public var rows:Int
    public var columns:Int
    public init(_ text:String="x") {kind = .text;self.text=text;children=[];rows=0;columns=0}
    public init(kind:MathKind) {
        self.init();self.kind=kind;text=""
        switch kind {
        case .text:text="x"
        case .sequence,.root:children=[MathTerm()]
        case .fraction,.power,.subscripted:children=[MathTerm(),MathTerm("2")]
        case .sum:children=[MathTerm("x"),MathTerm("i=1"),MathTerm("n")]
        case .integral:children=[MathTerm("x"),MathTerm("x"),MathTerm("0"),MathTerm("1")]
        case .matrix:rows=2;columns=2;children=[MathTerm("1"),MathTerm("0"),MathTerm("0"),MathTerm("1")]
        case .aligned:rows=2;columns=2;children=[MathTerm("x"),MathTerm("= 1"),MathTerm("y"),MathTerm("= 2")]
        }
    }
    public func validate()throws {
        var pending=[(self,0)],count=0,bytes=0
        while let (term,depth)=pending.popLast() {
            count += 1;bytes += term.text.utf8.count
            guard depth<=Self.maximumDepth,count<=Self.maximumTerms,bytes<=16384,term.children.count<=100 else{throw Self.invalid()}
            let valid:Bool=switch term.kind {
            case .text:term.children.isEmpty
            case .sequence:!term.children.isEmpty
            case .root:term.children.count==1
            case .fraction,.power,.subscripted:term.children.count==2
            case .sum:term.children.count==3
            case .integral:term.children.count==4
            case .aligned:(1...Self.maximumMatrixDimension).contains(term.rows) && term.columns==2 && term.children.count==term.rows*2
            case .matrix:(1...Self.maximumMatrixDimension).contains(term.rows) && (1...Self.maximumMatrixDimension).contains(term.columns) && term.children.count==term.rows*term.columns
            }
            guard valid,[MathKind.matrix,.aligned].contains(term.kind) || (term.rows==0 && term.columns==0),term.kind == .text || term.text.isEmpty else{throw Self.invalid()}
            pending += term.children.map{($0,depth+1)}
        }
    }
    private static func invalid()->NabError {NabError.invalid(L10n.text("La ecuación tiene una estructura inválida o supera los límites de tamaño y anidación."))}
    private enum CodingKeys:String,CodingKey {case kind,text,children,rows,columns}
    public init(from decoder:any Decoder)throws {
        guard decoder.codingPath.count<80 else{throw Self.invalid()}
        let c=try decoder.container(keyedBy:CodingKeys.self)
        kind=try c.decode(MathKind.self,forKey:.kind);text=try c.decodeIfPresent(String.self,forKey:.text) ?? ""
        rows=try c.decodeIfPresent(Int.self,forKey:.rows) ?? 0;columns=try c.decodeIfPresent(Int.self,forKey:.columns) ?? 0
        children=[]
        if c.contains(.children) {
            var values=try c.nestedUnkeyedContainer(forKey:.children)
            guard (values.count ?? 0)<=100 else{throw Self.invalid()}
            var total=1
            while !values.isAtEnd {
                let child=try values.decode(MathTerm.self)
                total += child.termCount
                guard total<=Self.maximumTerms else{throw Self.invalid()}
                children.append(child)
            }
        }
        try validate()
    }
    private var termCount:Int {1+children.reduce(0){$0+$1.termCount}}
    public func term(at path:[Int])->MathTerm? {
        var term=self
        for index in path {guard term.children.indices.contains(index) else{return nil};term=term.children[index]}
        return term
    }
    public func replacing(at path:[Int],with replacement:MathTerm)throws->MathTerm {
        guard path.count<=Self.maximumDepth else{throw Self.invalid()}
        func replace(_ term:MathTerm,_ rest:ArraySlice<Int>)throws->MathTerm {
            guard let index=rest.first else{return replacement}
            guard term.children.indices.contains(index) else{throw Self.invalid()}
            var next=term;next.children[index]=try replace(term.children[index],rest.dropFirst());return next
        }
        let next=try replace(self,path[...]);try next.validate();return next
    }
    public func wrapped(in kind:MathKind)->MathTerm {
        if kind == .text {return MathTerm(readable)}
        var next=MathTerm(kind:kind)
        next.children[0]=self
        if kind == .sequence {next.children.append(MathTerm(""))}
        return next
    }
    public func resizedGrid(rows:Int,columns:Int)throws->MathTerm {
        guard [MathKind.matrix,.aligned].contains(kind),(1...Self.maximumMatrixDimension).contains(rows),(1...Self.maximumMatrixDimension).contains(columns),kind != .aligned || columns==2 else{throw Self.invalid()}
        var next=self;next.rows=rows;next.columns=columns
        next.children=(0..<rows).flatMap {r in (0..<columns).map {c in r<self.rows && c<self.columns ? children[r*self.columns+c] : MathTerm("")}}
        try next.validate();return next
    }
    public var leafPaths:[[Int]] {
        func walk(_ term:MathTerm,_ path:[Int])->[[Int]] {
            term.children.isEmpty ? [path] : term.children.indices.flatMap{walk(term.children[$0],path+[$0])}
        }
        return walk(self,[])
    }
    public func childLabel(_ index:Int)->String {
        if kind == .aligned {return index%2==0 ? L10n.format("Lado izquierdo · fila %@",index/2+1) : L10n.format("Lado derecho · fila %@",index/2+1)}
        if kind == .matrix {return L10n.format("Fila %@, columna %@",index/max(1,columns)+1,index%max(1,columns)+1)}
        let labels:[String]=switch kind {
        case .fraction:[L10n.text("Numerador"),L10n.text("Denominador")]
        case .root:[L10n.text("Radicando")]
        case .power:[L10n.text("Base"),L10n.text("Exponente")]
        case .subscripted:[L10n.text("Base"),L10n.text("Subíndice")]
        case .sum:[L10n.text("Expresión"),L10n.text("Límite inferior"),L10n.text("Límite superior")]
        case .integral:[L10n.text("Expresión"),L10n.text("Variable"),L10n.text("Límite inferior"),L10n.text("Límite superior")]
        default:[]
        }
        return labels.indices.contains(index) ? labels[index] : L10n.format("Término %@",index+1)
    }
    public var readable:String {
        let v=children.map(\.readable)
        return switch kind {
        case .text:text.isEmpty ? "□" : text
        case .sequence:v.joined(separator:" ")
        case .fraction:"(\(v[0])) / (\(v[1]))"
        case .root:"√(\(v[0]))"
        case .power:"(\(v[0]))^(\(v[1]))"
        case .subscripted:"(\(v[0]))_(\(v[1]))"
        case .sum:"∑ [\(v[1])…\(v[2])] \(v[0])"
        case .integral:"∫ [\(v[2])…\(v[3])] \(v[0]) d\(v[1])"
        case .aligned:(0..<rows).map{v[($0*2)..<(($0*2+2))].joined(separator:" ")}.joined(separator:"; ")
        case .matrix:"["+(0..<rows).map{v[($0*columns)..<(($0+1)*columns)].joined(separator:", ")}.joined(separator:"; ")+"]"
        }
    }
}

extension MathExpression {
    /// Old expressions remain unchanged until the user edits their structure.
    public var root:MathTerm {
        get {
            if let structure{return structure}
            var term=MathTerm(kind:MathKind(rawValue:operation.rawValue) ?? .text)
            switch operation {
            case .text:term.text=first
            case .root:term.children=[MathTerm(first)]
            case .fraction,.power,.subscripted:term.children=[MathTerm(first),MathTerm(second)]
            case .sum:term.children=[MathTerm(first),MathTerm(lower),MathTerm(upper)]
            case .integral:term.children=[MathTerm(first),MathTerm(second),MathTerm(lower),MathTerm(upper)]
            }
            return term
        }
        set {structure=newValue}
    }
}
