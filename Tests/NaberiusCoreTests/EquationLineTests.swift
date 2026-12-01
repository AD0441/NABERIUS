import Foundation
import Testing
@testable import NaberiusCore

struct EquationLineTests {
    @Test(arguments:["x=a+b+c+d+e+f", "a+b-c+d-e+f", "a+(b+c)+[d-e]+f+g", "-a+1e-3+b+c", "a=-b+c+d", "a≤b+c+d"])
    func `proposals preserve every token and validate`(_ text:String)throws {
        let root=MathTerm(text),plans=EquationLinePlanner.plans(for:root)
        #expect(!plans.isEmpty)
        #expect(Set(plans.map(\.id)).count==plans.count)
        for plan in plans {
            try plan.result.validate()
            #expect(EquationLinePlanner.preservesContent(original:root,layout:plan.result))
            #expect(plan.result.term(at:plan.selection)?.kind == .text)
            var expression=MathExpression();expression.root=plan.result
            #expect(!LaTeX.equation(expression).contains("square"))
        }
    }
    @Test(arguments:["a=b", "(a+b+c)", "a+[b+c", "a+b)+c", "a\\foo+b+c", "a+\nb+c", "|a+b|+c+d", "a\tb+c", "1e-3", "-x"])
    func `ambiguous incomplete or unsplittable expressions are left for manual editing`(_ text:String) {
        #expect(EquationLinePlanner.plans(for:MathTerm(text)).isEmpty)
    }
    @Test func `compound subtrees and bracket groups remain whole`()throws {
        var fraction=MathTerm(kind:.fraction);fraction.children=[MathTerm("a+b"),MathTerm("c-d")]
        var root=MathTerm(kind:.sequence);root.children=[MathTerm("E="),fraction,MathTerm("+(f+g)+h+i+j")]
        let plans=EquationLinePlanner.plans(for:root)
        #expect(plans.contains{$0.aligned && $0.rows==3})
        for plan in plans {
            #expect(EquationLinePlanner.preservesContent(original:root,layout:plan.result))
            func contains(_ term:MathTerm)->Bool {term==fraction || term.children.contains(where:contains)}
            #expect(contains(plan.result))
            #expect(plan.result.children.filter{$0.readable.contains("(f+g)")}.count==1)
        }
        #expect(EquationLinePlanner.plans(for:fraction).isEmpty)
        #expect(EquationLinePlanner.plans(for:MathTerm(kind:.aligned)).isEmpty)
        var corrupt=try #require(plans.first).result;corrupt.children[1]=MathTerm("invented")
        #expect(!EquationLinePlanner.preservesContent(original:root,layout:corrupt))
    }
    @Test func `geometry follows paper columns margins labels and letter class`()throws {
        var template=try #require(DocumentTemplate.builtins.first{$0.id=="article-two-columns"})
        let two=EquationColumnGeometry.estimatedWidth(template:template,inline:false,number:nil)
        #expect(abs(two-((210-40-6)/2*72.27/25.4))<0.01)
        #expect(EquationColumnGeometry.estimatedWidth(template:template,inline:false,number:10)<two)
        template.effectiveLayout.columnCount=1
        let one=EquationColumnGeometry.estimatedWidth(template:template,inline:false,number:nil)
        #expect(one>two*2)
        template.effectiveLayout.documentClass = .letter;template.effectiveLayout.columnCount=2
        #expect(EquationColumnGeometry.estimatedWidth(template:template,inline:false,number:nil)==one)
    }
    @Test func `width records accept only bounded measurements of this document`() {
        let id=UUID(),foreign=UUID()
        let log="""
        NABERIUS-MATH:\(id):420.1pt:201.2pt
        NABERIUS-MATH:\(foreign):900pt:20pt
        NABERIUS-MATH:\(id):nanpt:200pt
        NABERIUS-MATH:\(id):400pt:0pt
        NABERIUS-MATH:\(id):250pt:200pt
        """
        let values=EquationWidth.read(log:log,allowed:[id])
        #expect(values.count==1 && values[id]?.naturalPT==250 && values[id]?.scale==0.8)
        #expect(EquationWidth(naturalPT:1,availablePT:100).scale==1)
    }
}
