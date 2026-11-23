import Foundation
import PDFKit
import Testing
@testable import NaberiusCore

struct StructuredMathTests {
    static var nested:MathTerm {
        var fraction=MathTerm(kind:.fraction);fraction.children=[MathTerm("x+1"),MathTerm("2")]
        var root=MathTerm(kind:.root);root.children=[fraction]
        var power=MathTerm(kind:.power);power.children=[root,MathTerm("3")];return power
    }
    @Test func `legacy equations decode unchanged and upgrade only after structured editing`()throws {
        let data=Data(#"{"operation":"fraction","first":"α + β","second":"2","lower":"i=1","upper":"n"}"#.utf8)
        let old=try JSONDecoder().decode(MathExpression.self,from:data)
        #expect(old.structure == nil);#expect(old.root.kind == .fraction)
        #expect(LaTeX.equation(old)=="\\frac{\\alpha  + \\beta }{2}")
        var document=NabDocument();var equation=AcademicNode(.equation);equation.math=old;document.insert(equation)
        let original=try NabArchive.decode(NabArchive.encode(document))
        #expect(original.schemaVersion==1);#expect(original.nodes[0].math==old)
        document.nodes[0].math.root=Self.nested
        let restored=try NabArchive.decode(NabArchive.encode(document))
        #expect(restored.schemaVersion==5);#expect(restored.nodes[0].id==equation.id)
        #expect(restored.nodes[0].math.root==Self.nested)
        #expect(LaTeX.equation(restored.nodes[0].math)=="{\\sqrt{\\frac{x+1}{2}}}^{3}")
        #expect(document.schemaVersion==1)
        var indefinite=MathExpression();indefinite.operation = .integral
        indefinite.first="x";indefinite.second="x";indefinite.lower="";indefinite.upper=""
        #expect(LaTeX.equation(indefinite)==#"\int_{}^{} x\,dx"#)
        indefinite.root=indefinite.root
        #expect(LaTeX.equation(indefinite)==#"\int_{}^{} x\,dx"#)
    }
    @Test func `matrix resize and subtree replacement preserve the other cells`()throws {
        var matrix=MathTerm(kind:.matrix)
        matrix=try matrix.replacing(at:[1],with:Self.nested)
        let expanded=try matrix.resizedGrid(rows:3,columns:3)
        #expect(expanded.children[1]==Self.nested)
        #expect(expanded.children[3].text=="0");#expect(expanded.children[4].text=="1")
        #expect(expanded.children[8].text=="")
        let edited=try expanded.replacing(at:[1,0,0,1],with:MathTerm("7"))
        #expect(edited.term(at:[1,0,0,1])?.text=="7")
        #expect(edited.children[4]==expanded.children[4])
        #expect(edited.leafPaths.count==11)
        var expression=MathExpression();expression.root=edited
        let source=LaTeX.equation(expression)
        #expect(source.contains("\\begin{bmatrix}"));#expect(source.contains("\\frac{x+1}{7}"))
        #expect(source.contains("\\square"));#expect(source.components(separatedBy:" \\\\ ").count==3)
        #expect(try JSONDecoder().decode(MathTerm.self,from:JSONEncoder().encode(edited))==edited)
    }
    @Test func `invalid structures depth sizes and code-like leaves do not become TeX commands`()throws {
        var empty=MathTerm(kind:.fraction);empty.children=[]
        #expect(throws:NabError.self){try empty.validate()}
        #expect(throws:NabError.self){try JSONDecoder().decode(MathTerm.self,from:JSONEncoder().encode(empty))}
        var deep=MathTerm()
        for _ in 0...MathTerm.maximumDepth {deep=deep.wrapped(in:.root)}
        #expect(throws:NabError.self){try deep.validate()}
        #expect(throws:NabError.self){try JSONDecoder().decode(MathTerm.self,from:JSONEncoder().encode(deep))}
        var wide=MathTerm(kind:.sequence);wide.children=Array(repeating:try MathTerm(kind:.matrix).resizedGrid(rows:10,columns:10),count:20)
        #expect(throws:NabError.self){try wide.validate()}
        #expect(throws:NabError.self){try wide.resizedGrid(rows:11,columns:1)}
        var invalidMatrix=MathTerm(kind:.matrix);invalidMatrix.columns=Int.max
        #expect(throws:NabError.self){try invalidMatrix.validate()}
        var expression=MathExpression();expression.root=MathTerm(#"x \input{secret} & 50%"#)
        #expect(LaTeX.equation(expression).contains(#"\input{secret}"#) == false)
        #expect(LaTeX.equation(expression).contains("\\textbackslash{}"))
        var document=NabDocument();var equation=AcademicNode(.equation);equation.math.root=Self.nested;document.insert(equation)
        #expect(throws:NabError.self){try NabArchive.validate(document)}
    }
    @Test func `structured equations and internal references travel between documents`()throws {
        var source=NabDocument();var equation=AcademicNode(.equation);equation.math.root=Self.nested;source.insert(equation)
        var reference=AcademicNode(.crossReference);reference.targetID=equation.id;source.insert(reference)
        let fragment=DocumentFragment.selection(Array(source.blocks.dropFirst()),from:source)
        let restored=try NabArchive.decode(NabArchive.encode(fragment));var target=NabDocument()
        target.blocks += try DocumentFragment.importBlocks(restored,into:&target)
        let copied=try #require(target.nodes.first{$0.kind == .equation})
        #expect(copied.id != equation.id);#expect(copied.math.root==Self.nested)
        #expect(target.nodes.first{$0.kind == .crossReference}?.targetID==copied.id)
        #expect(try NabArchive.decode(NabArchive.encode(target)).nodes==target.nodes)
    }
    @Test func `aligned lines preserve both sides during resize and serialization`()throws {
        var lines=MathTerm(kind:.aligned);lines.children[1]=Self.nested
        lines=try lines.resizedGrid(rows:3,columns:2)
        #expect(lines.children[1]==Self.nested);#expect(lines.children[5].text=="")
        #expect(throws:NabError.self){try lines.resizedGrid(rows:3,columns:3)}
        var expression=MathExpression();expression.root=lines
        #expect(LaTeX.equation(expression).contains("\\begin{aligned}"))
        #expect(try JSONDecoder().decode(MathExpression.self,from:JSONEncoder().encode(expression))==expression)
    }
    @Test func `recovery retains structured formulas and matrix dimensions`()async throws {
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:directory)}
        var document=NabDocument();var equation=AcademicNode(.equation);equation.math.root=try MathTerm(kind:.matrix).resizedGrid(rows:3,columns:3);document.insert(equation)
        let disk=DocumentDisk();try await disk.recovery(document,directory:directory)
        let (restored,_)=try await disk.read(directory.appendingPathComponent(document.id.uuidString+".nab"))
        #expect(restored.schemaVersion==5);#expect(restored.nodes==document.nodes)
    }
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"] == "1"),arguments:[false,true])
    func `nested formulas and matrices compose real inline and block math offline`(_ inline:Bool)async throws {
        var document=NabDocument();document.blocks=[Block("Before formula.")]
        var equation=AcademicNode(.equation);equation.inline=inline;equation.numbered = !inline
        var matrix=MathTerm(kind:.matrix);matrix=try matrix.resizedGrid(rows:3,columns:3);matrix.children[0]=Self.nested
        equation.math.root=matrix;document.insert(equation);document.blocks.append(Block("After formula."))
        if !inline,ProcessInfo.processInfo.environment["NABERIUS_EDITING_FIXTURE"] != nil {
            document.metadata.title="Ecuaciones y tablas";document.metadata.abstract="Documento sintético para comprobar edición y composición local."
            var other=AcademicNode(.equation);other.math.root=Self.nested;document.insert(other)
            var table=AcademicNode(.table);table.caption="Resultados de prueba";table.rows=[["Nombre","Valor","Unidad"],["Primera","1","A"],["Intermedia","2","B"],["Última","3","C"]];table.normalizeTableIdentity();document.insert(table)
        }
        var aligned=AcademicNode(.equation);aligned.inline=inline;aligned.math.root=MathTerm(kind:.aligned);document.insert(aligned)
        let restored=try NabArchive.decode(NabArchive.encode(document))
        // Explicit development preparation only; normal validation remains offline.
        let prepare=ProcessInfo.processInfo.environment["NABERIUS_PREPARE_MATH"] == "1"
        let result=try await Composer.compile(restored,engine:try #require(Composer.detectedEngine()),allowNetwork:prepare)
        defer{try? FileManager.default.removeItem(at:result.pdf.deletingLastPathComponent())}
        if !inline,let target=ProcessInfo.processInfo.environment["NABERIUS_EDITING_FIXTURE"] {
            let directory=URL(fileURLWithPath:target);try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
            try NabArchive.encode(restored).write(to:directory.appendingPathComponent("Ecuaciones-y-tablas.nab"))
            let output=directory.appendingPathComponent("Ecuaciones-y-tablas.pdf")
            if FileManager.default.fileExists(atPath:output.path){try FileManager.default.removeItem(at:output)}
            try FileManager.default.copyItem(at:result.pdf,to:output)
            try LaTeX.writeProject(restored,at:directory.appendingPathComponent("source"))
        }
        let pdf=try #require(PDFDocument(url:result.pdf));#expect(pdf.pageCount>0)
        #expect(pdf.string?.contains("Before formula.")==true);#expect(pdf.string?.contains("After formula.")==true)
    }
}
