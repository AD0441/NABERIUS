import Foundation
import Testing
@testable import NaberiusCore

struct MathToolsTests {
    @Test func `catalog is unique searchable by name symbol and command`()throws {
        #expect(Set(MathTools.all.map(\.id)).count==MathTools.all.count)
        #expect(MathTools.search("epsilon").contains{$0.symbol=="ε"})
        #expect(MathTools.search("\\forall").contains{$0.symbol=="∀"})
        #expect(MathTools.search("fraccion raiz",category:.recipes).map(\.id)==["fraction-root"])
        #expect(MathTools.search("→").contains{$0.symbol=="→"})
        #expect(MathTools.search("matriz",category:.greek).isEmpty)
        #expect(MathTools.search("sin resultado deliberado").isEmpty)
    }
    @Test func `symbols append to the active leaf or keep a selected structure as a sibling`()throws {
        var root=MathTerm(kind:.fraction);root.children=[MathTerm("x"),MathTerm("2")]
        let alpha=try #require(MathTools.tool("symbol-α"))
        let edit=try alpha.applying(to:root,at:[1])
        #expect(edit.root.children[0]==root.children[0] && edit.root.children[1].text=="2α")
        #expect(edit.selection==[1])
        let wrap=try alpha.applying(to:root,at:[])
        #expect(wrap.root.kind == .sequence && wrap.root.children[0]==root)
        #expect(wrap.selection==[1] && wrap.root.children[1].text=="α")
        #expect(throws:NabError.self){try alpha.applying(to:root,at:[8])}
    }
    @Test func `all recipes are valid preserve surrounding parts and choose a leaf`()throws {
        for tool in MathTools.all where tool.category == .recipes {
            var root=MathTerm(kind:.power);root.children=[MathTerm("a+b"),MathTerm("3")]
            let edit=try tool.applying(to:root,at:[0])
            try edit.root.validate()
            #expect(edit.root.children[1]==root.children[1])
            #expect(edit.root.term(at:edit.selection)?.kind == .text)
            if !tool.id.hasPrefix("identity") {#expect(edit.root.readable.contains("a+b"))}
        }
        let identity=try #require(MathTools.tool("identity-3")).applying(to:MathTerm(),at:[]).root
        #expect(identity.rows==3 && identity.columns==3)
        #expect(identity.children.map(\.text)==["1","0","0","0","1","0","0","0","1"])
    }
    @Test func `every offered symbol has an explicit mathematical TeX representation`() {
        for tool in MathTools.all {
            guard let symbol=tool.symbol else{continue}
            #expect(!LaTeX.mathText(symbol).contains("\\text{"),Comment(rawValue:tool.name))
        }
    }
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"]=="1"))
    func `recipes and new symbols remain portable and compile with real LaTeX`()async throws {
        var document=NabDocument()
        document.blocks=[Block()]
        for tool in MathTools.all where tool.category == .recipes {
            var equation=AcademicNode(.equation)
            equation.math.root=try tool.applying(to:MathTerm("x"),at:[]).root
            document.insert(equation)
        }
        var symbols=AcademicNode(.equation)
        symbols.math.root=MathTerm(MathTools.all.compactMap(\.symbol).joined(separator:" "))
        document.insert(symbols)
        document.schemaVersion=document.minimumSchemaVersion
        let restored=try NabArchive.decode(NabArchive.encode(document))
        #expect(restored.nodes==document.nodes)
        let result=try await Composer.compile(restored,engine:#require(Composer.detectedEngine()))
        #expect(FileManager.default.fileExists(atPath:result.pdf.path))
        await Composer.discard(result)
    }
}
