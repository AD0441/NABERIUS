import Foundation
import Testing
@testable import NaberiusCore

struct SemanticMetadataTests {
    @Test func inlineEquationsDoNotConsumeNumbers() {
        var document=NabDocument()
        var inline=AcademicNode(.equation);inline.inline=true
        let displayed=AcademicNode(.equation)
        var unnumbered=AcademicNode(.equation);unnumbered.numbered=false
        let next=AcademicNode(.equation),unplaced=AcademicNode(.equation)
        for node in [inline,displayed,unnumbered,next] {document.insert(node)}
        document.nodes.append(unplaced)
        #expect(document.number(of:inline.id)==nil)
        #expect(document.number(of:displayed.id)==1)
        #expect(document.number(of:unnumbered.id)==nil)
        #expect(document.number(of:next.id)==2)
        #expect(document.number(of:unplaced.id)==nil)
        #expect(document.crossReference(displayed.id)==L10n.text("Ecuación")+" 1")
    }

    @Test(arguments:[",",",,"," ; ; ",",; ,,,;"])
    func punctuationOnlyAuthorsExportSafely(_ authors:String)throws {
        var reference=Reference();reference.title="Prueba bibliográfica";reference.authors=authors
        let json=try Bibliography.cslJSON([reference])
        let records=try #require(JSONSerialization.jsonObject(with:json) as? [[String:Any]])
        #expect(records.count==1)
        #expect(records[0]["title"] as? String==reference.title)
        let people=try #require(records[0]["author"] as? [[String:String]])
        #expect(people.allSatisfy{$0.values.allSatisfy{!$0.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty}})
        var document=NabDocument();document.references=[reference]
        var citation=AcademicNode(.citation);citation.referenceIDs=[reference.id];document.insert(citation)
        #expect(try Bibliography.render(document).citations[citation.id]?.isEmpty==false)
    }

    @Test func ordinaryAuthorNamesKeepTheirStructure()throws {
        var reference=Reference();reference.authors="Pérez, Ana; Instituto de Estudios; Soto, Luis"
        let people=try #require(reference.csl["author"] as? [[String:String]])
        #expect(people==[["family":"Pérez","given":"Ana"],["literal":"Instituto de Estudios"],["family":"Soto","given":"Luis"]])
    }
}
