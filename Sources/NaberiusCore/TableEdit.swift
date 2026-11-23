import Foundation

public enum TableAction:Equatable,Sendable {
    case insertRow(Int),removeRow(Int),moveRow(Int,Int)
    case insertColumn(Int),removeColumn(Int),moveColumn(Int,Int)
    public var label:String {switch self {
    case .insertRow:L10n.text("Insertar fila");case .removeRow:L10n.text("Quitar fila");case .moveRow:L10n.text("Mover fila")
    case .insertColumn:L10n.text("Insertar columna");case .removeColumn:L10n.text("Quitar columna");case .moveColumn:L10n.text("Mover columna")
    }}
}

public enum TableEdit {
    /// Moves use a final destination index. The header row stays at index zero.
    public static func applying(_ action:TableAction,to node:AcademicNode)throws->AcademicNode {
        guard node.kind == .table,!node.rows.isEmpty,let width=node.rows.first?.count,width>0,node.rows.allSatisfy({$0.count==width}),node.rows.count<=TablePaste.maximumRows,width<=TablePaste.maximumColumns else{throw invalid()}
        var result=node;result.normalizeTableIdentity()
        guard Set(result.rowIDs).count==result.rowIDs.count,Set(result.columnIDs).count==result.columnIDs.count else{throw invalid()}
        func row(_ i:Int)->Bool {result.rows.indices.contains(i)}
        func column(_ i:Int)->Bool {(0..<width).contains(i)}
        func bodyRow(_ i:Int)->Bool {row(i) && (!node.header || i>0)}
        switch action {
        case .insertRow(let i):
            guard (0...result.rows.count).contains(i),result.rows.count<TablePaste.maximumRows,!node.header || i>0 else{throw invalid()}
            result.rows.insert(Array(repeating:"",count:width),at:i);result.rowIDs.insert(UUID(),at:i)
        case .removeRow(let i):
            guard bodyRow(i),result.rows.count>1 else{throw invalid()}
            result.rows.remove(at:i);result.rowIDs.remove(at:i)
        case .moveRow(let from,let to):
            guard bodyRow(from),bodyRow(to) else{throw invalid()}
            let content=result.rows.remove(at:from),id=result.rowIDs.remove(at:from)
            result.rows.insert(content,at:to);result.rowIDs.insert(id,at:to)
        case .insertColumn(let i):
            guard (0...width).contains(i),width<TablePaste.maximumColumns else{throw invalid()}
            for r in result.rows.indices {result.rows[r].insert("",at:i)}
            result.columnIDs.insert(UUID(),at:i)
        case .removeColumn(let i):
            guard column(i),width>1 else{throw invalid()}
            for r in result.rows.indices {result.rows[r].remove(at:i)}
            result.columnIDs.remove(at:i)
        case .moveColumn(let from,let to):
            guard column(from),column(to) else{throw invalid()}
            for r in result.rows.indices {var cells=result.rows[r];let value=cells.remove(at:from);cells.insert(value,at:to);result.rows[r]=cells}
            let id=result.columnIDs.remove(at:from);result.columnIDs.insert(id,at:to)
        }
        return result
    }
    private static func invalid()->NabError {NabError.invalid(L10n.text("No se puede modificar esa fila o columna. El encabezado permanece primero y la tabla debe conservar al menos una fila y una columna."))}
}
