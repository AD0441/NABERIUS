import Foundation
import CryptoKit
import NaberiusCore

@main struct RenderBenchmark {
    static func identifier(_ value:Int)->UUID {UUID(uuidString:String(format:"00000000-0000-0000-0000-%012x",value))!}
    static func document(_ count:Int)->NabDocument {
        var d=NabDocument(template:DocumentTemplate.builtins.first{$0.id=="letter"}!)
        d.id=identifier(1);d.blocks=[];d.metadata.bibliography=false
        for i in 0..<count {
            var node=AcademicNode(.table);node.id=identifier(10000+i);node.caption="Tabla \(i)";node.rows=[["Variable","Valor"],["Muestra","12"]]
            var block=Block();block.id=identifier(20000+i);block.runs=[TextRun("\u{fffc}",nodeID:node.id)]
            d.nodes.append(node);d.blocks.append(block)
        }
        d.insert(AcademicNode(.tableList));d.nodes[d.nodes.count-1].id=identifier(50000)
        d.blocks[d.blocks.count-1].id=identifier(50001);d.blocks[d.blocks.count-1].runs=[TextRun("\u{fffc}",nodeID:identifier(50000))]
        return d
    }
    static func main()throws {
        let counts=CommandLine.arguments.dropFirst().compactMap(Int.init)
        for count in counts {
            let d=document(count)
            var samples:[Double]=[],output=""
            for _ in 0..<3 {
                let start=ContinuousClock.now
                output=LaTeX.source(d)
                let elapsed=start.duration(to:.now).components
                samples.append(Double(elapsed.seconds)+Double(elapsed.attoseconds)/1e18)
            }
            let hash=SHA256.hash(data:Data(output.utf8)).map{String(format:"%02x",$0)}.joined()
            let result:[String:Any]=["objects":count,"medianSeconds":samples.sorted()[1],"samplesSeconds":samples,"sourceSHA256":hash,"sourceBytes":output.utf8.count]
            let data=try JSONSerialization.data(withJSONObject:result,options:.sortedKeys)
            print(String(decoding:data,as:UTF8.self))
        }
    }
}
