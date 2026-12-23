import Testing
@testable import NaberiusCore

struct DocumentIndexTests {
    @Test func placementsPreserveDocumentOrderAndFirstOrdinal() {
        var document=NabDocument()
        let first=AcademicNode(.table),second=AcademicNode(.table),unplaced=AcademicNode(.table)
        document.insert(first)
        document.blocks[1].runs.append(TextRun("\u{fffc}",nodeID:first.id))
        document.insert(second);document.nodes.append(unplaced)
        let index=DocumentIndex(document)
        #expect(index.orderedNodes.map(\.id)==[first.id,first.id,second.id])
        #expect(index.number(of:first.id)==1)
        #expect(index.number(of:second.id)==3)
        #expect(index.number(of:unplaced.id)==nil)
        #expect(index.crossReference(second.id)==L10n.text("Tabla")+" 3")
    }
    @Test func indexesAreSnapshotsAndNewRendersFollowReorderedContent() {
        var document=NabDocument()
        let first=AcademicNode(.table),second=AcademicNode(.table)
        document.insert(first);document.insert(second)
        let before=DocumentIndex(document)
        document.blocks.swapAt(1,2)
        let after=DocumentIndex(document)
        #expect(before.number(of:first.id)==1)
        #expect(after.number(of:first.id)==2)
        #expect(after.orderedNodes.map(\.id)==[second.id,first.id])
    }
    @Test func headingsMissingTargetsAndIndependentCountersRemainExplicit() {
        var document=NabDocument()
        let heading=Block("Resultados",style:.heading1)
        document.blocks=[heading]
        let figure=AcademicNode(.figure),table=AcademicNode(.table),note=AcademicNode(.footnote)
        document.insert(figure);document.insert(table);document.insert(note)
        let index=DocumentIndex(document)
        #expect(index.crossReference(heading.id)==heading.text)
        #expect(index.number(of:figure.id)==1)
        #expect(index.number(of:table.id)==1)
        #expect(index.number(of:note.id)==1)
        #expect(index.crossReference(nil)==L10n.text("⚠ Destino no encontrado"))
        #expect(index.nodesByID[table.id]==table)
    }
    @Test func duplicateStoredIdentitiesKeepFirstLookupBeforeValidationRejectsThem() {
        var document=NabDocument()
        let first=AcademicNode(.table)
        var duplicate=first;duplicate.caption="Otra entrada"
        document.insert(first);document.nodes.append(duplicate)
        let index=DocumentIndex(document)
        #expect(index.nodesByID[first.id]==first)
        #expect(index.orderedNodes==[first])
        #expect(throws:(any Error).self){try NabArchive.validate(document)}
    }
}
