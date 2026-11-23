import AppKit
import Testing
import NaberiusCore
@testable import Naberius

@MainActor struct ObjectEditingTests {
    private func session()->Session {
        _=NSApplication.shared
        let result=Session(supportDirectory:FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),preferences:UserDefaults(suiteName:UUID().uuidString))
        result.new();result.automaticPreview=false;result.undo.groupsByEvent=false;return result
    }
    private func finish(_ session:Session) {session.autosaveForTestingCleanup();try? FileManager.default.removeItem(at:session.support)}
    @Test func `nested equation edits keep identity selection and one reversible document operation`()throws {
        let session=session();defer{finish(session)}
        let equation=AcademicNode(.equation)
        session.mutate("Fixture",registerUndo:false){$0.insert(equation)}
        session.selectedNode=equation.id
        let cursor=session.document?.cursor,blocks=session.document?.blocks
        var fraction=MathTerm(kind:.fraction);fraction.children[0]=MathTerm(kind:.root)
        session.undo.beginUndoGrouping();#expect(session.updateEquation(equation.id,root:fraction));session.undo.endUndoGrouping()
        #expect(session.document?.nodes.first?.id==equation.id)
        #expect(session.document?.schemaVersion==5)
        #expect(session.document?.cursor==cursor);#expect(session.document?.blocks==blocks)
        #expect(session.selectedNode==equation.id)
        session.undo.undo();#expect(session.document?.nodes.first?.math.structure == nil)
        session.undo.redo();#expect(session.document?.nodes.first?.math.root==fraction)
        var invalid=MathTerm(kind:.fraction);invalid.children=[]
        let previous=session.document
        #expect(session.updateEquation(equation.id,root:invalid)==false)
        #expect(session.document==previous)
        #expect(session.updateEquation(UUID(),root:MathTerm())==false)
    }
    @Test func `active table actions retain logical cell through moves undo and paste`()throws {
        let session=session();defer{finish(session)}
        var original=AcademicNode(.table);original.rows=[["Name","Value"],["A","1"],["B","2"],["C","3"]];original.normalizeTableIdentity()
        session.mutate("Fixture",registerUndo:false){$0.insert(original)}
        let owner=NativeTextView();owner.session=session
        let grid=InlineTableEditor(owner:owner,session:session,node:original)
        grid.focus(row:2,column:1)
        session.undo.beginUndoGrouping();#expect(grid.perform(.moveRow(2,1)));session.undo.endUndoGrouping()
        #expect(grid.activeCell?.row==original.rowIDs[2]);#expect(grid.activeCell?.column==original.columnIDs[1])
        let moved=try #require(session.document?.nodes.first)
        #expect(moved.rows[1]==["B","2"])
        session.undo.undo();grid.sync(try #require(session.document?.nodes.first))
        #expect(session.document?.nodes.first==original);#expect(grid.activeCell?.row==original.rowIDs[2])
        session.undo.redo();grid.sync(try #require(session.document?.nodes.first))
        #expect(session.document?.nodes.first==moved)
        session.undo.beginUndoGrouping();#expect(grid.perform(.insertColumn(1)));session.undo.endUndoGrouping()
        let inserted=try #require(session.document?.nodes.first),field=TableCellField()
        field.rowID=original.rowIDs[2];field.columnID=inserted.columnIDs[1]
        let pasteboard=NSPasteboard.withUniqueName();defer{pasteboard.releaseGlobally()}
        pasteboard.setString("X\tY",forType:.string)
        session.undo.beginUndoGrouping();#expect(grid.pasteCells(from:pasteboard,at:field));session.undo.endUndoGrouping()
        #expect(session.document?.nodes.first?.rows[1]==["B","X","Y"])
        session.undo.undo();#expect(session.document?.nodes.first==inserted)
        #expect(try NabArchive.decode(NabArchive.encode(try #require(session.document))).nodes.first==inserted)
    }
    @Test func `table menus follow active cell and protect header boundaries`()throws {
        let session=session();defer{finish(session)}
        var table=AcademicNode(.table);table.rows=[["Header","H"],["A","1"],["B","2"]];table.normalizeTableIdentity()
        session.mutate("Fixture",registerUndo:false){$0.insert(table)}
        let owner=NativeTextView();owner.session=session
        let grid=InlineTableEditor(owner:owner,session:session,node:table)
        grid.focus(row:0,column:0)
        let headerMenu=try #require(grid.cellMenu().items.first?.submenu)
        #expect(headerMenu.items[0].isEnabled==false);#expect(headerMenu.items[2].isEnabled==false)
        grid.focus(row:2,column:1)
        let bodyMenu=try #require(grid.cellMenu().items.first?.submenu)
        #expect(bodyMenu.items[0].isEnabled);#expect(bodyMenu.items[2].isEnabled)
        #expect(bodyMenu.items.last?.isEnabled==false)
        session.undo.beginUndoGrouping();#expect(grid.perform(.removeRow(2)));session.undo.endUndoGrouping()
        #expect(grid.activeCell?.row==table.rowIDs[1])
        #expect(session.document?.nodes.first?.rows.count==2)
    }

    @Test func `native column moves preserve active cell and undo the complete reorder`() throws {
        let session = session()
        defer { finish(session) }
        var original = AcademicNode(.table)
        original.rows = [["Name", "Value", "Unit"], ["A", "1", "kg"], ["B", "2", "m"]]
        original.normalizeTableIdentity()
        session.mutate("Fixture", registerUndo: false) { $0.insert(original) }
        let owner = NativeTextView()
        owner.session = session
        let grid = InlineTableEditor(owner: owner, session: session, node: original)
        grid.focus(row: 2, column: 0)
        session.undo.beginUndoGrouping()
        grid.table.moveColumn(1, toColumn: 3)
        grid.table.moveColumn(3, toColumn: 2)
        session.undo.endUndoGrouping()
        #expect(session.document?.nodes.first?.rows.last == ["2", "B", "m"])
        #expect(grid.activeCell?.column == original.columnIDs[0])
        session.undo.undo()
        grid.sync(try #require(session.document?.nodes.first))
        #expect(session.document?.nodes.first == original)
        #expect(grid.table.tableColumns.dropFirst().map(\.identifier.rawValue) == original.columnIDs.map(\.uuidString))
        #expect(grid.tableView(grid.table, shouldReorderColumn: 1, toColumn: 0) == false)
        #expect(grid.tableView(grid.table, pasteboardWriterForRow: 0) == nil)
        #expect(grid.tableView(grid.table, pasteboardWriterForRow: 1) != nil)
    }

}
