import AppKit
import NaberiusCore

final class TableCellField:NSTextField {
    weak var grid:InlineTableEditor?
    var rowID:UUID?
    var columnID:UUID?
    var registeredEdit=false
    override func mouseDown(with event:NSEvent) {
        grid?.activate(self)
        super.mouseDown(with:event)
    }
    override func menu(for event:NSEvent)->NSMenu? {grid?.activate(self);return grid?.cellMenu() ?? super.menu(for:event)}
}
final class TableFieldEditor:NSTextView {
    weak var grid:InlineTableEditor?
    weak var field:TableCellField?
    override var undoManager:UndoManager? {grid?.session?.undo ?? super.undoManager}
    override func paste(_ sender:Any?) {if let field,grid?.pasteCells(from:.general,at:field)==true{return};super.paste(sender)}
    override func pasteAsPlainText(_ sender:Any?) {paste(sender)}
    override func performKeyEquivalent(with event:NSEvent)->Bool {
        grid?.handleMoveShortcut(event)==true || super.performKeyEquivalent(with:event)
    }
    override func keyDown(with event:NSEvent) {if grid?.handleMoveShortcut(event)==true{return};super.keyDown(with:event)}
    override func menu(for event:NSEvent)->NSMenu? {if let field {grid?.activate(field)};return grid?.cellMenu() ?? super.menu(for:event)}
}
private final class TableRowHandle:NSTextField {
    override func hitTest(_ point:NSPoint)->NSView? {nil}
}

private final class TableHeaderView: NSTableHeaderView {
    weak var grid: InlineTableEditor?
    override func mouseDown(with event: NSEvent) {
        guard let undo = grid?.session?.undo else { super.mouseDown(with: event); return }
        undo.beginUndoGrouping()
        defer { undo.endUndoGrouping() }
        super.mouseDown(with: event)
    }
}

final class TableFieldCell:NSTextFieldCell {
    weak var grid:InlineTableEditor?
    override func fieldEditor(for controlView:NSView)->NSTextView? {
        guard let grid,let field=controlView as? TableCellField else{return nil}
        grid.fieldEditor.field=field;return grid.fieldEditor
    }
}

final class InlineTableEditor:NSView,NSTableViewDataSource,NSTableViewDelegate,NSTextFieldDelegate {
    weak var owner:NativeTextView?
    weak var session:Session?
    let nodeID:UUID
    private var node:AcademicNode
    let fieldEditor=TableFieldEditor()
    let table=NSTableView()
    private let scroll=NSScrollView()
    private let heading=NSTextField(labelWithString:"")
    private let hint=NSTextField(wrappingLabelWithString:L10n.text("Tab: siguiente celda · ⌘V: pegar rango · ⌘⌃ y flechas: mover · Esc: terminar"))
    private let rowPopup=NSPopUpButton(frame:.zero,pullsDown:true)
    private let columnPopup=NSPopUpButton(frame:.zero,pullsDown:true)
    private let actions=NSStackView()
    private var activeRowID:UUID?
    private var activeColumnID:UUID?
    private var handlingColumnMove=false
    private var updating=false
    private var controlsKey=""
    private var lastWidth=0.0
    private var font:NSFont
    private static let rowDrag=NSPasteboard.PasteboardType("cl.sebastianpasten.Naberius.table-row")
    private var activeRow:Int {node.rowIDs.firstIndex(where:{$0==activeRowID}) ?? 0}
    private var activeColumn:Int {node.columnIDs.firstIndex(where:{$0==activeColumnID}) ?? 0}
    var activeCell:(row:UUID,column:UUID)? {guard let activeRowID,let activeColumnID else{return nil};return (activeRowID,activeColumnID)}
    init(owner:NativeTextView,session:Session,node:AcademicNode) {
        self.owner=owner;self.session=session;nodeID=node.id;self.node=node
        activeRowID=node.rowIDs.first;activeColumnID=node.columnIDs.first
        font=DocumentFonts.font(family:session.document?.template.font ?? DocumentTypography.defaultFont,size:13)
        super.init(frame:.zero)
        fieldEditor.isFieldEditor=true;fieldEditor.grid=self
        wantsLayer=true;layer?.cornerRadius=5;layer?.borderWidth=1
        heading.font = .systemFont(ofSize:11,weight:.semibold);heading.lineBreakMode = .byTruncatingTail
        heading.setContentCompressionResistancePriority(.defaultLow,for:.horizontal);heading.setContentHuggingPriority(.defaultLow,for:.horizontal)
        hint.font = .systemFont(ofSize:10);hint.textColor = .secondaryLabelColor;hint.maximumNumberOfLines=2
        for popup in [rowPopup,columnPopup] {popup.controlSize = .small;popup.font = .systemFont(ofSize:11)}
        let done=NSButton(title:L10n.text("Listo"),target:self,action:#selector(closeEditor));done.bezelStyle = .rounded;done.controlSize = .small
        for view in [rowPopup,columnPopup,done] {actions.addArrangedSubview(view)}
        actions.spacing=5
        let toolbar=NSStackView(views:[heading,actions])
        toolbar.orientation = .vertical
        toolbar.alignment = .leading
        toolbar.spacing=5
        toolbar.edgeInsets=NSEdgeInsets(top:5,left:7,bottom:5,right:7)
        toolbar.setHuggingPriority(.required,for:.vertical)
        let header=TableHeaderView()
        header.grid=self
        table.delegate=self;table.dataSource=self;table.headerView=header;table.rowHeight=32
        table.gridStyleMask=[.solidHorizontalGridLineMask,.solidVerticalGridLineMask];table.intercellSpacing=NSSize(width:1,height:1)
        table.selectionHighlightStyle = .none;table.columnAutoresizingStyle = .noColumnAutoresizing;table.allowsColumnReordering=true
        table.registerForDraggedTypes([Self.rowDrag]);table.setDraggingSourceOperationMask(.move,forLocal:true)
        scroll.documentView=table;scroll.hasVerticalScroller=true;scroll.hasHorizontalScroller=true;scroll.autohidesScrollers=true
        let stack=NSStackView(views:[toolbar,scroll,hint]);stack.orientation = .vertical;stack.alignment = .leading;stack.spacing=0
        addSubview(stack);stack.translatesAutoresizingMaskIntoConstraints=false;scroll.translatesAutoresizingMaskIntoConstraints=false
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo:leadingAnchor),stack.trailingAnchor.constraint(equalTo:trailingAnchor),stack.topAnchor.constraint(equalTo:topAnchor),stack.bottomAnchor.constraint(equalTo:bottomAnchor),scroll.widthAnchor.constraint(equalTo:stack.widthAnchor),toolbar.widthAnchor.constraint(equalTo:stack.widthAnchor),scroll.heightAnchor.constraint(greaterThanOrEqualToConstant:100)])
        rebuildColumns();updateControls();updateColors()
    }
    required init?(coder:NSCoder) {fatalError(L10n.text("init(coder:) has not been implemented"))}
    override func viewDidChangeEffectiveAppearance() {super.viewDidChangeEffectiveAppearance();updateColors()}
    override func viewDidMoveToWindow() {super.viewDidMoveToWindow();updateColors()}
    private func updateColors() {effectiveAppearance.performAsCurrentDrawingAppearance {layer?.backgroundColor=NSColor.controlBackgroundColor.cgColor;layer?.borderColor=NSColor.separatorColor.cgColor}}
    override var acceptsFirstResponder:Bool {true}
    override func layout() {
        let orientation:NSUserInterfaceLayoutOrientation=bounds.width<260 ? .vertical : .horizontal
        if actions.orientation != orientation {actions.orientation=orientation;actions.alignment = .leading}
        super.layout()
        if abs(bounds.width-lastWidth)>1 {lastWidth=bounds.width;for column in table.tableColumns.dropFirst() {column.width=max(100,min(240,(bounds.width-52)/Double(max(1,node.columnIDs.count))))}}
    }
    private func updateControls() {
        let key="\(activeRow):\(activeColumn):\(node.rows.count):\(node.columnIDs.count):\(node.header)"
        guard key != controlsKey else{return};controlsKey=key
        heading.stringValue=L10n.format("Tabla %@ · fila %@, columna %@",session?.document?.number(of:nodeID) ?? 0,activeRow+1,activeColumn+1)
        rowPopup.menu=axisMenu(row:true,title:true);columnPopup.menu=axisMenu(row:false,title:true)
        rowPopup.toolTip=L10n.text("Acciones sobre la fila activa. El encabezado permanece primero.")
        columnPopup.toolTip=L10n.text("Acciones sobre la columna activa. Arrastra su encabezado para moverla.")
    }
    private func rebuildColumns() {
        let wasUpdating=updating;updating=true;defer{updating=wasUpdating}
        let wanted=["row-handle"]+node.columnIDs.map(\.uuidString)
        if table.tableColumns.map({$0.identifier.rawValue}) != wanted {
            for column in table.tableColumns {table.removeTableColumn(column)}
            let handle=NSTableColumn(identifier:NSUserInterfaceItemIdentifier("row-handle"));handle.title="#";handle.width=30;handle.minWidth=30;handle.maxWidth=30;handle.resizingMask=[];table.addTableColumn(handle)
            for id in node.columnIDs {let column=NSTableColumn(identifier:NSUserInterfaceItemIdentifier(id.uuidString));column.width=120;column.minWidth=80;column.maxWidth=400;table.addTableColumn(column)}
        }
        for (index,column) in table.tableColumns.dropFirst().enumerated() {column.title=L10n.format("Columna %@",index+1)}
        table.reloadData()
    }
    func sync(_ updated:AcademicNode) {
        let row=activeRow,column=activeColumn,structure=updated.rowIDs != node.rowIDs || updated.columnIDs != node.columnIDs
        let wasEditing=window?.firstResponder === fieldEditor
        updating=true;defer{updating=false}
        node=updated
        if !node.rowIDs.contains(where:{$0==activeRowID}) {activeRowID=node.rowIDs[min(row,node.rowIDs.count-1)]}
        if !node.columnIDs.contains(where:{$0==activeColumnID}) {activeColumnID=node.columnIDs[min(column,node.columnIDs.count-1)]}
        updateControls()
        if structure {rebuildColumns();if wasEditing && !handlingColumnMove {focus(row:activeRow,column:activeColumn)};return}
        let visible=table.rows(in:table.visibleRect);guard visible.location != NSNotFound else{return}
        for r in visible.location..<min(node.rows.count,NSMaxRange(visible)) {for c in node.columnIDs.indices {
            if let field=table.view(atColumn:c+1,row:r,makeIfNecessary:false) as? TableCellField,field.stringValue != node.rows[r][c] {field.stringValue=node.rows[r][c];field.currentEditor()?.string=node.rows[r][c]}
        }}
    }
    func numberOfRows(in tableView:NSTableView)->Int {node.rows.count}
    func tableView(_ tableView:NSTableView,heightOfRow row:Int)->CGFloat {
        guard row<node.rows.count else{return 32}
        return min(130,max(32,node.rows[row].enumerated().map {index,value in
            let width=max(30,(table.tableColumns.indices.contains(index+1) ? table.tableColumns[index+1].width : 120)-12)
            return ceil((value as NSString).boundingRect(with:NSSize(width:width,height:2000),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:[.font:font]).height)+12
        }.max() ?? 32))
    }
    func tableView(_ tableView:NSTableView,viewFor tableColumn:NSTableColumn?,row:Int)->NSView? {
        guard let tableColumn,row<node.rows.count else{return nil}
        if tableColumn.identifier.rawValue=="row-handle" {let handle=TableRowHandle(labelWithString:String(row+1));handle.font = .monospacedDigitSystemFont(ofSize:10,weight:.regular);handle.textColor = .secondaryLabelColor;handle.toolTip=L10n.text("Arrastra el número para mover la fila.");return handle}
        guard let c=node.columnIDs.firstIndex(where:{$0.uuidString==tableColumn.identifier.rawValue}) else{return nil}
        let identifier=NSUserInterfaceItemIdentifier("NaberiusTableCell")
        let field=(tableView.makeView(withIdentifier:identifier,owner:self) as? TableCellField) ?? TableCellField()
        if !(field.cell is TableFieldCell) {let cell=TableFieldCell(textCell:"");cell.grid=self;field.cell=cell}
        field.identifier=identifier;field.grid=self;field.rowID=node.rowIDs[row];field.columnID=node.columnIDs[c]
        field.delegate=self;field.isEditable=true;field.isSelectable=true;field.isBordered=false;field.drawsBackground=false
        field.cell?.wraps=true;field.cell?.isScrollable=false;field.maximumNumberOfLines=0;field.lineBreakMode = .byWordWrapping
        field.font=node.header && row==0 ? NSFontManager.shared.convert(font,toHaveTrait:.boldFontMask) : font
        field.stringValue=node.rows[row][c];field.setAccessibilityLabel(L10n.format("Fila %@, columna %@",row+1,c+1));return field
    }
    func activate(_ field:TableCellField) {activeRowID=field.rowID;activeColumnID=field.columnID;updateControls()}
    func controlTextDidBeginEditing(_ notification:Notification) {if let field=notification.object as? TableCellField {field.registeredEdit=false;activate(field)}}
    func controlTextDidChange(_ notification:Notification) {
        guard !updating,let field=notification.object as? TableCellField,let session,let r=node.rowIDs.firstIndex(where:{$0==field.rowID}),let c=node.columnIDs.firstIndex(where:{$0==field.columnID}) else{return}
        session.mutate(L10n.text("Editar celda"),registerUndo:!field.registeredEdit) {document in
            guard let i=document.nodes.firstIndex(where:{$0.id==nodeID}),r<document.nodes[i].rows.count,c<document.nodes[i].rows[r].count else{return}
            document.nodes[i].rows[r][c]=field.stringValue
        }
        field.registeredEdit=true;table.noteHeightOfRows(withIndexesChanged:IndexSet(integer:r))
    }
    func control(_ control:NSControl,textView:NSTextView,doCommandBy command:Selector)->Bool {
        guard let field=control as? TableCellField,let r=node.rowIDs.firstIndex(where:{$0==field.rowID}),let c=node.columnIDs.firstIndex(where:{$0==field.columnID}) else{return false}
        if command == #selector(NSResponder.cancelOperation(_:)) {closeEditor();return true}
        let forward=command == #selector(NSResponder.insertTab(_:)),backward=command == #selector(NSResponder.insertBacktab(_:)),nextRow=command == #selector(NSResponder.insertNewline(_:))
        guard forward || backward || nextRow else{return false}
        var row=r,column=c
        if nextRow {row += 1} else if forward {column += 1;if column==node.columnIDs.count {column=0;row += 1}} else {column -= 1;if column<0 {column=node.columnIDs.count-1;row -= 1}}
        if row<0 {closeEditor();return true}
        if row>=node.rows.count {guard perform(.insertRow(node.rows.count)) else{return true}}
        focus(row:min(row,node.rows.count-1),column:column);return true
    }
    func focus(row:Int=0,column:Int=0) {
        guard node.rows.indices.contains(row),node.columnIDs.indices.contains(column) else{return}
        activeRowID=node.rowIDs[row];activeColumnID=node.columnIDs[column];updateControls()
        table.scrollRowToVisible(row);table.scrollColumnToVisible(column+1)
        if let field=table.view(atColumn:column+1,row:row,makeIfNecessary:true) as? TableCellField {window?.makeFirstResponder(field);field.selectText(nil)}
    }
    @discardableResult func perform(_ action:TableAction,restoreFocus:Bool=true)->Bool {
        guard let session,let current=session.document?.nodes.first(where:{$0.id==nodeID}) else{return false}
        do {
            let updated=try TableEdit.applying(action,to:current);guard updated != current else{return true}
            if restoreFocus {window?.makeFirstResponder(self)}
            session.mutate(action.label) {document in if let i=document.nodes.firstIndex(where:{$0.id==nodeID}) {document.nodes[i]=updated}}
            switch action {case .insertRow(let row):activeRowID=updated.rowIDs[row];case .insertColumn(let column):activeColumnID=updated.columnIDs[column];default:break}
            sync(updated);if restoreFocus {focus(row:activeRow,column:activeColumn)};return true
        } catch {session.error=error.localizedDescription;return false}
    }
    @discardableResult func pasteCells(from pasteboard:NSPasteboard,at field:TableCellField)->Bool {
        let tsv=NSPasteboard.PasteboardType("public.utf8-tab-separated-values-text")
        guard let text=pasteboard.string(forType:tsv) ?? pasteboard.string(forType:.string),text.contains("\t") || text.contains("\n") || text.contains("\r"),let session,let current=session.document?.nodes.first(where:{$0.id==nodeID}),let row=current.rowIDs.firstIndex(where:{$0==field.rowID}),let column=current.columnIDs.firstIndex(where:{$0==field.columnID}) else{return false}
        do {
            let cells=try TablePaste.parse(text);guard cells.count>1 || (cells.first?.count ?? 0)>1 else{return false}
            let updated=try TablePaste.applying(cells,to:current,row:row,column:column);window?.makeFirstResponder(self)
            session.mutate(L10n.text("Pegar celdas")) {document in if let i=document.nodes.firstIndex(where:{$0.id==nodeID}) {document.nodes[i]=updated}}
            sync(updated);table.noteHeightOfRows(withIndexesChanged:IndexSet(integersIn:row..<row+cells.count));focus(row:row,column:column)
        } catch {session.error=error.localizedDescription}
        return true
    }
    private func action(_ key:String)->TableAction {
        switch key {
        case "row.before":.insertRow(activeRow);case "row.after":.insertRow(activeRow+1);case "row.delete":.removeRow(activeRow)
        case "row.up":.moveRow(activeRow,activeRow-1);case "row.down":.moveRow(activeRow,activeRow+1)
        case "column.before":.insertColumn(activeColumn);case "column.after":.insertColumn(activeColumn+1);case "column.delete":.removeColumn(activeColumn)
        case "column.left":.moveColumn(activeColumn,activeColumn-1);default:.moveColumn(activeColumn,activeColumn+1)
        }
    }
    private func axisMenu(row:Bool,title:Bool)->NSMenu {
        let menu=NSMenu();menu.autoenablesItems=false
        if title {menu.addItem(withTitle:row ? L10n.text("Filas") : L10n.text("Columnas"),action:nil,keyEquivalent:"")}
        let entries:[(String,String)]=row ? [("row.before",L10n.text("Insertar fila antes")),("row.after",L10n.text("Insertar fila después")),("row.delete",L10n.text("Eliminar fila activa")),("row.up",L10n.text("Mover fila arriba")),("row.down",L10n.text("Mover fila abajo"))] : [("column.before",L10n.text("Insertar columna antes")),("column.after",L10n.text("Insertar columna después")),("column.delete",L10n.text("Eliminar columna activa")),("column.left",L10n.text("Mover columna a la izquierda")),("column.right",L10n.text("Mover columna a la derecha"))]
        for (key,label) in entries {let item=NSMenuItem(title:label,action:#selector(runMenuAction(_:)),keyEquivalent:"");item.target=self;item.representedObject=key;item.isEnabled=(try? TableEdit.applying(action(key),to:node)) != nil;menu.addItem(item)}
        return menu
    }
    func cellMenu()->NSMenu {
        let menu=NSMenu();let rows=NSMenuItem(title:L10n.text("Filas"),action:nil,keyEquivalent:"");rows.submenu=axisMenu(row:true,title:false);menu.addItem(rows)
        let columns=NSMenuItem(title:L10n.text("Columnas"),action:nil,keyEquivalent:"");columns.submenu=axisMenu(row:false,title:false);menu.addItem(columns)
        menu.addItem(.separator())
        menu.addItem(withTitle:L10n.text("Cortar"),action:#selector(NSText.cut(_:)),keyEquivalent:"")
        menu.addItem(withTitle:L10n.text("Copiar"),action:#selector(NSText.copy(_:)),keyEquivalent:"")
        menu.addItem(withTitle:L10n.text("Pegar"),action:#selector(NSText.paste(_:)),keyEquivalent:"")
        return menu
    }
    @objc private func runMenuAction(_ item:NSMenuItem) {if let key=item.representedObject as? String {_=perform(action(key))}}
    func handleMoveShortcut(_ event:NSEvent)->Bool {
        guard event.modifierFlags.contains([.command,.control]) else{return false}
        let key:String
        switch event.keyCode {case 123:key="column.left";case 124:key="column.right";case 125:key="row.down";case 126:key="row.up";default:return false}
        let value=action(key);if (try? TableEdit.applying(value,to:node)) != nil {_=perform(value)};return true
    }
    func tableViewSelectionDidChange(_ notification:Notification) {guard !updating,node.rowIDs.indices.contains(table.selectedRow) else{return};activeRowID=node.rowIDs[table.selectedRow];updateControls()}
    func tableView(_ tableView:NSTableView,shouldReorderColumn columnIndex:Int,toColumn newColumnIndex:Int)->Bool {columnIndex>0 && newColumnIndex>0}
    func tableViewColumnDidMove(_ notification:Notification) {
        guard !updating,let old=notification.userInfo?["NSOldColumn"] as? Int,let new=notification.userInfo?["NSNewColumn"] as? Int,old>0,new>0,old != new else{return}
        handlingColumnMove=true;defer{handlingColumnMove=false}
        _=perform(.moveColumn(old-1,new-1),restoreFocus:false)
    }
    func tableView(_ tableView:NSTableView,pasteboardWriterForRow row:Int)->(any NSPasteboardWriting)? {
        guard node.rowIDs.indices.contains(row),!node.header || row>0 else{return nil}
        let item=NSPasteboardItem();item.setString(nodeID.uuidString+"|"+node.rowIDs[row].uuidString,forType:Self.rowDrag);return item
    }
    private func draggedRow(_ info:any NSDraggingInfo,destination:Int)->(Int,Int)? {
        guard (info.draggingSource as? NSTableView) === table,let value=info.draggingPasteboard.string(forType:Self.rowDrag) else{return nil}
        let pieces=value.split(separator:"|");guard pieces.count==2,pieces[0]==Substring(nodeID.uuidString),let id=UUID(uuidString:String(pieces[1])),let from=node.rowIDs.firstIndex(of:id),(0...node.rows.count).contains(destination) else{return nil}
        let to=destination>from ? destination-1 : destination
        guard from != to,(try? TableEdit.applying(.moveRow(from,to),to:node)) != nil else{return nil};return (from,to)
    }
    func tableView(_ tableView:NSTableView,validateDrop info:any NSDraggingInfo,proposedRow row:Int,proposedDropOperation operation:NSTableView.DropOperation)->NSDragOperation {
        guard draggedRow(info,destination:row) != nil else{return []}
        tableView.setDropRow(row,dropOperation:.above);return .move
    }
    func tableView(_ tableView:NSTableView,acceptDrop info:any NSDraggingInfo,row:Int,dropOperation operation:NSTableView.DropOperation)->Bool {
        guard operation == .above,let (from,to)=draggedRow(info,destination:row) else{return false};activeRowID=node.rowIDs[from];return perform(.moveRow(from,to))
    }
    @objc private func closeEditor() {owner?.finishTableEditing()}
}
