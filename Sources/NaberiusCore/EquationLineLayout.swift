import Foundation

public struct EquationWidth:Equatable,Sendable {
    public let naturalPT:Double
    public let availablePT:Double
    public var scale:Double {min(1,availablePT/max(naturalPT,0.001))}
    public init(naturalPT:Double,availablePT:Double) {self.naturalPT=naturalPT;self.availablePT=availablePT}
    public static func read(log:String,allowed:Set<UUID>)->[UUID:Self] {
        guard let expression=try? NSRegularExpression(pattern:#"(?m)^NABERIUS-MATH:([A-Fa-f0-9-]{36}):([0-9.]+)pt:([0-9.]+)pt\s*$"#) else{return [:]}
        var result:[UUID:Self]=[:]
        for match in expression.matches(in:log,range:NSRange(log.startIndex...,in:log)) {
            let ns=log as NSString
            guard let id=UUID(uuidString:ns.substring(with:match.range(at:1))),allowed.contains(id),
                  let natural=Double(ns.substring(with:match.range(at:2))),let available=Double(ns.substring(with:match.range(at:3))),
                  natural.isFinite,available.isFinite,(0...16384).contains(natural),(1...2000).contains(available) else{continue}
            result[id]=Self(naturalPT:natural,availablePT:available)
        }
        return result
    }
}
public enum EquationColumnGeometry {
    public static let pointsPerMM=72.27/25.4
    public static func estimatedWidth(template:DocumentTemplate,inline:Bool,number:Int?)->Double {
        let layout=template.effectiveLayout
        let paper=template.paper=="a4paper" ? 210.0 : 215.9
        let columns=layout.documentClass == .letter ? 1 : layout.columnCount
        let textMM=paper-(layout.marginLeftMM ?? template.marginMM)-(layout.marginRightMM ?? template.marginMM)
        let width=(textMM-Double(columns-1)*layout.columnSeparationMM)/Double(columns)*pointsPerMM
        let reserve:Double
        if inline {reserve=max(0,layout.paragraphIndentMM)*pointsPerMM+1}
        else if let number {reserve=2*(Double(String(number).count+2)*0.55+1)*template.fontSize}
        else {reserve=0}
        return max(1,width-reserve)
    }
}
public struct EquationLinePlan:Identifiable,Sendable {
    public let id:String
    public let original:MathTerm
    public let result:MathTerm
    public let rows:Int
    public let aligned:Bool
    public var label:String {aligned ? L10n.format("%@ líneas alineadas",rows) : L10n.format("%@ líneas continuadas",rows)}
    public var selection:[Int] {[1]+(result.children[1].leafPaths.first ?? [])}
}
/// Layout-only proposals. Compound terms are opaque; signs and character order
/// stay in the original stream. Nothing evaluates or rewrites the mathematics.
public enum EquationLinePlanner {
    private enum Unit:Equatable {case character(Character),term(MathTerm)}
    public static func plans(for root:MathTerm)->[EquationLinePlan] {
        guard (try? root.validate()) != nil,[MathKind.text,.sequence].contains(root.kind) else{return []}
        let units=stream(root)
        guard units.count<20000,!units.contains(where:{if case .character(let c)=$0 {return c=="\\" || c=="\"" || "|∣‖⟨⟩".contains(c) || c.isNewline || (c.isWhitespace && c != " ")};return false}) else{return []}
        var previous=[Int?](repeating:nil,count:units.count),next=previous,last:Int?
        for index in units.indices {previous[index]=last;if units[index] != .character(" ") {last=index}}
        last=nil
        for index in units.indices.reversed() {next[index]=last;if units[index] != .character(" ") {last=index}}
        var stack:[Character]=[],cuts:[Int]=[],relationCuts=Set<Int>()
        for index in units.indices {
            guard case .character(let c)=units[index] else{continue}
            if "([{".contains(c) {stack.append(c);continue}
            if ")]}".contains(c) {
                let expected:Character=c==")" ? "(" : (c=="]" ? "[" : "{")
                guard stack.popLast()==expected else{return []}
                continue
            }
            guard stack.isEmpty,"+-=≤≥≈≡".contains(c),let before=previous[index],let after=next[index],canEnd(units[before]),canStart(units[after]) else{continue}
            if (c=="+" || c=="-"),case .character(let e)=units[before],"eE".contains(e),let digit=previous[before],case .character(let d)=units[digit],d.isNumber || d=="." {continue}
            cuts.append(index)
            if "=≤≥≈≡".contains(c) {relationCuts.insert(index)}
        }
        guard stack.isEmpty,!cuts.isEmpty,cuts.count<=64 else{return []}
        let starts=[0]+cuts,ends=cuts+[units.count]
        let parts=zip(starts,ends).map{start,end in pack(Array(units[start..<end]))}
        let relation=starts.firstIndex(where:{relationCuts.contains($0)})
        if parts.count==2,relation==1 {return []} // Do not put a lone LHS on its own line.
        var proposals:[EquationLinePlan]=[]
        func append(_ values:[MathTerm],lhs:MathTerm?,aligned:Bool) {
            guard values.count>=2 else{return}
            for rows in 2...min(3,values.count) {
                let groups=balanced(values,rows:rows)
                var result=MathTerm(kind:.aligned);result.rows=rows;result.columns=2;result.children=[]
                for (index,group) in groups.enumerated() {
                    result.children += [index==0 ? (lhs ?? MathTerm(" ")) : MathTerm(" "),pack(group.flatMap(stream))]
                }
                guard (try? result.validate()) != nil,preservesContent(original:root,layout:result) else{continue}
                proposals.append(EquationLinePlan(id:(aligned ? "aligned-" : "continued-")+String(rows),original:root,result:result,rows:rows,aligned:aligned))
            }
        }
        if let relation,relation>0 {
            append(Array(parts[relation...]),lhs:pack(parts[..<relation].flatMap(stream)),aligned:true)
        }
        append(parts,lhs:nil,aligned:false)
        return proposals
    }
    public static func preservesContent(original:MathTerm,layout:MathTerm)->Bool {
        guard layout.kind == .aligned,(try? original.validate()) != nil,(try? layout.validate()) != nil else{return false}
        return semantic(stream(original))==semantic(layout.children.flatMap(stream))
    }
    private static func canEnd(_ unit:Unit)->Bool {
        if case .character(let c)=unit {return !"+-=*/<>≤≥≈≡,;:([{ ".contains(c)}
        return true
    }
    private static func canStart(_ unit:Unit)->Bool {
        if case .character(let c)=unit {return !"+-=*/<>≤≥≈≡,;:)]} ".contains(c)}
        return true
    }
    private static func stream(_ term:MathTerm)->[Unit] {
        if term.kind == .sequence {
            var output:[Unit]=[]
            for child in term.children {if !output.isEmpty {output.append(.character(" "))};output += stream(child)}
            return output
        }
        if term.kind == .text,!term.text.isEmpty {return term.text.map{.character($0)}}
        return [.term(term)]
    }
    private static func semantic(_ units:[Unit])->[Unit] {units.filter{$0 != .character(" ")}}
    private static func pack(_ units:[Unit])->MathTerm {
        var parts:[MathTerm]=[],text=""
        func flush(){if !text.isEmpty {parts.append(MathTerm(text));text=""}}
        for unit in units {switch unit {case .character(let c):text.append(c);case .term(let term):flush();parts.append(term)}}
        flush()
        if parts.count==1 {return parts[0]}
        if parts.isEmpty {return MathTerm(" ")}
        var result=MathTerm(kind:.sequence);result.children=parts;return result
    }
    private static func balanced(_ values:[MathTerm],rows:Int)->[[MathTerm]] {
        let count=values.count
        let weights=values.map{Double(max(1,$0.readable.count))}
        var sums=[0.0];for weight in weights {sums.append(sums.last!+weight)}
        var scores=Array(repeating:Array(repeating:Double.infinity,count:count+1),count:rows+1)
        var cuts=Array(repeating:Array(repeating:0,count:count+1),count:rows+1);scores[0][0]=0
        for row in 1...rows {for end in row...count {for start in (row-1)..<end {
            let score=max(scores[row-1][start],sums[end]-sums[start])
            if score<scores[row][end] {scores[row][end]=score;cuts[row][end]=start}
        }}}
        var groups:[[MathTerm]]=[],end=count
        for row in (1...rows).reversed(){let start=cuts[row][end];groups.insert(Array(values[start..<end]),at:0);end=start}
        return groups
    }
}
