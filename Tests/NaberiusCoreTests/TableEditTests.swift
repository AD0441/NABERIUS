import Foundation
import PDFKit
import Testing
@testable import NaberiusCore

struct TableEditTests {
    static var sample:AcademicNode {
        var table=AcademicNode(.table);table.rows=[["Name","Value","Unit"],["First","1","A"],["Middle","2","B"],["Last","3","C"]];table.caption="Test table";table.normalizeTableIdentity();return table
    }
    @Test func `middle insertion and removal preserve unaffected row and column identities`()throws {
        let original=Self.sample
        let row=try TableEdit.applying(.insertRow(2),to:original)
        #expect(row.rows[2]==["","",""]);#expect(row.rowIDs[3]==original.rowIDs[2]);#expect(row.columnIDs==original.columnIDs)
        #expect(try TableEdit.applying(.removeRow(2),to:row)==original)
        let column=try TableEdit.applying(.insertColumn(1),to:original)
        #expect(column.rows[2]==["Middle","","2","B"]);#expect(column.columnIDs[2]==original.columnIDs[1])
        #expect(column.rowIDs==original.rowIDs)
        #expect(try TableEdit.applying(.removeColumn(1),to:column)==original)
        let removed=try TableEdit.applying(.removeRow(2),to:original)
        #expect(removed.rows.last==original.rows.last);#expect(removed.rowIDs.last==original.rowIDs.last)
    }
    @Test func `moves preserve header object identity and connected references`()throws {
        let original=Self.sample
        let moved=try TableEdit.applying(.moveRow(2,3),to:original)
        #expect(moved.rowIDs==[original.rowIDs[0],original.rowIDs[1],original.rowIDs[3],original.rowIDs[2]])
        #expect(moved.rows[0]==original.rows[0]);#expect(moved.header)
        let columns=try TableEdit.applying(.moveColumn(0,2),to:moved)
        #expect(columns.rows[0]==["Value","Unit","Name"])
        #expect(columns.columnIDs==[original.columnIDs[1],original.columnIDs[2],original.columnIDs[0]])
        #expect(columns.id==original.id);#expect(columns.caption==original.caption)
        var document=NabDocument();document.insert(columns);var reference=AcademicNode(.crossReference);reference.targetID=columns.id;document.insert(reference)
        let restored=try NabArchive.decode(NabArchive.encode(document))
        #expect(restored.nodes.first==columns);#expect(restored.nodes.last?.targetID==original.id)
        let pasted=try TablePaste.applying([["Replaced"]],to:columns,row:2,column:2)
        #expect(pasted.rows[2][2]=="Replaced");#expect(pasted.rowIDs==columns.rowIDs)
    }
    @Test(arguments:[TableAction.removeRow(0),.moveRow(0,2),.moveRow(2,0),.insertRow(0),.removeRow(-1),.moveColumn(1,3),.removeColumn(3)])
    func `invalid destinations and header moves are rejected atomically`(_ action:TableAction)throws {
        let original=Self.sample
        #expect(throws:NabError.self){try TableEdit.applying(action,to:original)}
    }
    @Test func `first and last positions work without a header while minimum dimensions remain`()throws {
        var table=Self.sample;table.header=false
        let moved=try TableEdit.applying(.moveRow(0,3),to:table)
        #expect(moved.rowIDs.last==table.rowIDs.first)
        #expect(try TableEdit.applying(.moveRow(3,0),to:moved)==table)
        let beginning=try TableEdit.applying(.insertRow(0),to:table);#expect(beginning.rows.count==5)
        var smallest=AcademicNode(.table);smallest.header=false;smallest.rows=[["Only"]];smallest.normalizeTableIdentity()
        #expect(throws:NabError.self){try TableEdit.applying(.removeRow(0),to:smallest)}
        #expect(throws:NabError.self){try TableEdit.applying(.removeColumn(0),to:smallest)}
    }
    @Test(arguments:[true,false])
    func `ambiguous table identities are rejected by the archive`(_ duplicateRow:Bool)throws {
        var table=Self.sample
        if duplicateRow {table.rowIDs[1]=table.rowIDs[0]} else {table.columnIDs[1]=table.columnIDs[0]}
        var document=NabDocument();document.insert(table)
        #expect(throws:NabError.self){try NabArchive.encode(document)}
    }
    @Test func `row and column limits cannot be exceeded`()throws {
        var table=AcademicNode(.table);table.rows=Array(repeating:Array(repeating:"",count:30),count:200);table.normalizeTableIdentity()
        #expect(throws:NabError.self){try TableEdit.applying(.insertRow(1),to:table)}
        #expect(throws:NabError.self){try TableEdit.applying(.insertColumn(1),to:table)}
    }
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"] == "1"))
    func `reordered long tables keep all rows in a real two column PDF`()async throws {
        var table=Self.sample;table.rows=[table.rows[0]]+(1...90).map{["Record \($0)","\($0)","Unit"]};table.normalizeTableIdentity()
        table=try TableEdit.applying(.moveRow(45,1),to:table);table=try TableEdit.applying(.moveColumn(0,2),to:table)
        var document=NabDocument();var layout=document.template.effectiveLayout;layout.columnCount=2;document.template.layout=layout;document.insert(table)
        let result=try await Composer.compile(document,engine:try #require(Composer.detectedEngine()),allowNetwork:false)
        defer{try? FileManager.default.removeItem(at:result.pdf.deletingLastPathComponent())}
        let text=try #require(PDFDocument(url:result.pdf)?.string)
        for index in 1...90 {#expect(text.contains("Record \(index)"))}
        #expect(table.rows[1].last=="Record 45")
    }
}
