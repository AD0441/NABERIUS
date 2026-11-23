import SwiftUI
import AppKit
import NaberiusCore

extension Session {
    @discardableResult func updateEquation(_ id:UUID,root:MathTerm)->Bool {
        guard let node=document?.nodes.first(where:{$0.id==id && $0.kind == .equation}),node.math.root != root else{return false}
        do {try root.validate()} catch {self.error=error.localizedDescription;return false}
        mutate(L10n.text("Editar ecuación")) {document in
            if let index=document.nodes.firstIndex(where:{$0.id==id}) {document.nodes[index].math.root=root}
        }
        return true
    }
}

struct EquationEditorView:View {
    let session:Session
    let nodeID:UUID
    let finish:()->Void
    @State private var path:[Int]=[]
    private var node:AcademicNode? {session.document?.nodes.first{$0.id==nodeID}}
    private var root:MathTerm {node?.math.root ?? MathTerm("")}
    private var selected:MathTerm {root.term(at:path) ?? root}
    var body:some View {
        VStack(alignment:.leading,spacing:14) {
            HStack {
                Text(L10n.text("Editar ecuación")).font(.headline)
                Spacer()
                Button(L10n.text("Listo"),action:finish).keyboardShortcut(.escape,modifiers:[])
            }
            ScrollView([.horizontal,.vertical]) {
                MathCanvas(term:root,path:[],selection:path,select:{path=$0})
                    .font(.system(size:22,design:.serif)).padding(12).frame(minWidth:480,minHeight:100)
            }.frame(height:155).background(Color(nsColor:.textBackgroundColor),in:.rect(cornerRadius:8))
            HStack {
                Button {if !path.isEmpty {path.removeLast()}} label:{Label(L10n.text("Subir nivel"),systemImage:"arrow.turn.up.left")}.disabled(path.isEmpty)
                Text(selectionLabel).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                Spacer()
                Button {navigate(-1)} label:{Image(systemName:"chevron.left")}.help(L10n.text("Parte anterior"))
                Button {navigate(1)} label:{Image(systemName:"chevron.right")}.help(L10n.text("Parte siguiente"))
            }.controlSize(.small)
            if selected.kind == .text {
                EquationValueField(value:Binding(get:{selected.text},set:{replace(MathTerm($0))}),identity:path,onNavigate:navigate,onFinish:finish)
                    .frame(height:30).accessibilityLabel(selectionLabel)
            } else if [MathKind.matrix,.aligned].contains(selected.kind) {
                HStack {
                    Stepper(L10n.format("Filas: %@",selected.rows),value:Binding(get:{selected.rows},set:{resize(rows:$0,columns:selected.columns)}),in:1...MathTerm.maximumMatrixDimension)
                    if selected.kind == .matrix {Stepper(L10n.format("Columnas: %@",selected.columns),value:Binding(get:{selected.columns},set:{resize(rows:selected.rows,columns:$0)}),in:1...MathTerm.maximumMatrixDimension)}
                }.controlSize(.small)
            } else {Text(L10n.text("Selecciona una parte de la fórmula para editarla o añadir una estructura.")).font(.caption).foregroundStyle(.secondary).frame(height:30)}
            HStack {
                Menu(L10n.text("Añadir estructura")) {
                    ForEach(MathKind.allCases.filter{$0 != .text && $0 != .sequence},id:\.rawValue) {kind in
                        Button(kind.label){wrap(kind)}
                    }
                }
                Button(L10n.text("Añadir término")){wrap(.sequence)}
                Menu(L10n.text("Símbolos")) {
                    ForEach(["α","β","γ","δ","ε","η","θ","κ","λ","μ","ν","ξ","π","ρ","σ","τ","φ","ψ","ω","Γ","Δ","Σ","Ω","∞","×","÷","≤","≥","≠","∂","∇","∈","ℝ","ℕ","ℤ"],id:\.self){symbol in
                        Button(symbol){if selected.kind == .text {replace(MathTerm(selected.text+symbol))} else {appendTerm(symbol)}}
                    }
                }
                Button(L10n.text("Vaciar parte")){replace(MathTerm(""))}
                Spacer()
            }.controlSize(.small)
            HStack {
                Button(L10n.text("Componer con LaTeX")){session.renderEquation(nodeID)}.disabled(session.renderingEquation)
                if session.renderingEquation {ProgressView().controlSize(.small)}
                if let node,session.equationImages[node.math] != nil {Label(L10n.text("Prueba actualizada"),systemImage:"checkmark.circle").font(.caption).foregroundStyle(.secondary)}
                Spacer()
            }
            if let node,let image=session.equationImages[node.math] {
                Image(nsImage:image).renderingMode(.template).resizable().scaledToFit().foregroundStyle(.primary).frame(maxWidth:.infinity,maxHeight:50).accessibilityLabel(root.readable)
            } else {Text(L10n.text("Vista de estructura. Compón para ver la tipografía matemática del motor.")).font(.caption).foregroundStyle(.secondary)}
            Text(L10n.text("Tab / ⇧Tab: cambiar de parte · Esc: volver al documento")).font(.caption).foregroundStyle(.secondary)
        }.padding(18).frame(width:570,height:590)
            .onChange(of:root){if root.term(at:path)==nil {path=[]}}
    }
    private var selectionLabel:String {
        guard let last=path.last,let parent=root.term(at:Array(path.dropLast())) else{return L10n.text("Expresión completa")}
        return parent.childLabel(last)
    }
    @discardableResult private func replace(_ value:MathTerm)->Bool {
        do {return session.updateEquation(nodeID,root:try root.replacing(at:path,with:value))} catch {session.error=error.localizedDescription;return false}
    }
    private func appendTerm(_ text:String) {
        var next=selected
        if next.kind == .sequence {next.children.append(MathTerm(text))} else {next=next.wrapped(in:.sequence);next.children[1]=MathTerm(text)}
        if replace(next) {path.append(next.children.count-1)}
    }
    private func wrap(_ kind:MathKind) {
        if kind == .sequence {appendTerm("");return}
        if replace(selected.wrapped(in:kind)),![MathKind.matrix,.aligned].contains(kind) {path += [0]}
    }
    private func resize(rows:Int,columns:Int) {
        do {replace(try selected.resizedGrid(rows:rows,columns:columns))} catch {session.error=error.localizedDescription}
    }
    @discardableResult private func navigate(_ direction:Int)->Bool {
        let leaves=root.leafPaths
        guard let index=leaves.firstIndex(of:path) else {
            guard let first=leaves.first(where:{$0.starts(with:path)}) ?? leaves.first else{return false}
            path=first;return true
        }
        let next=index+direction
        guard leaves.indices.contains(next) else{return false}
        path=leaves[next];return true
    }
}

private struct MathCanvas:View {
    let term:MathTerm
    let path:[Int]
    let selection:[Int]
    let select:([Int])->Void
    private func child(_ index:Int)->MathCanvas {MathCanvas(term:term.children[index],path:path+[index],selection:selection,select:select)}
    var body:some View {
        Group {
            switch term.kind {
            case .text:
                Button {select(path)} label:{Text(term.text.isEmpty ? "□" : term.text).padding(.horizontal,4).padding(.vertical,3).background(selection==path ? Brand.accent.opacity(0.14) : Color.clear,in:.rect(cornerRadius:3))}
                    .buttonStyle(.plain).accessibilityLabel(term.readable)
            case .sequence:HStack(spacing:5){ForEach(term.children.indices,id:\.self){child($0)}}
            case .fraction:VStack(spacing:3){child(0);Rectangle().frame(height:1);child(1)}.fixedSize()
            case .root:HStack(spacing:1){Text("√").font(.system(size:32,design:.serif));child(0).overlay(alignment:.top){Rectangle().frame(height:1)}}
            case .power:HStack(alignment:.top,spacing:1){child(0);child(1).font(.system(size:14,design:.serif)).offset(y:-5)}
            case .subscripted:HStack(alignment:.bottom,spacing:1){child(0);child(1).font(.system(size:14,design:.serif)).offset(y:5)}
            case .sum: HStack(spacing:6){VStack(spacing:1){child(2).font(.system(size:12,design:.serif));Text("∑").font(.system(size:34,design:.serif));child(1).font(.system(size:12,design:.serif))};child(0)}
            case .integral:HStack(spacing:5){VStack(spacing:1){child(3).font(.system(size:12,design:.serif));Text("∫").font(.system(size:34,design:.serif));child(2).font(.system(size:12,design:.serif))};child(0);Text("d");child(1)}
            case .aligned:Grid(horizontalSpacing:5,verticalSpacing:5){ForEach(0..<term.rows,id:\.self){row in GridRow {child(row*2).gridColumnAlignment(.trailing);child(row*2+1).gridColumnAlignment(.leading)}}}.fixedSize()
            case .matrix:HStack(spacing:4){MatrixBracket(right:false).stroke(lineWidth:1).frame(width:6);Grid(horizontalSpacing:10,verticalSpacing:5){ForEach(0..<term.rows,id:\.self){row in GridRow {ForEach(0..<term.columns,id:\.self){column in child(row*term.columns+column)}}}};MatrixBracket(right:true).stroke(lineWidth:1).frame(width:6)}.fixedSize()
            }
        }.foregroundStyle(.primary)
    }
}

/// A narrow AppKit bridge gives Tab/Shift-Tab predictable mathematical navigation.
private struct EquationValueField:NSViewRepresentable {
    @Binding var value:String
    let identity:[Int]
    let onNavigate:(Int)->Bool
    let onFinish:()->Void
    func makeCoordinator()->Coordinator {Coordinator(self)}
    func makeNSView(context:Context)->NSTextField {
        let field=EquationValueTextField();field.bezelStyle = .roundedBezel;field.font = .systemFont(ofSize:16);field.delegate=context.coordinator
        field.placeholderString=L10n.text("Símbolos / texto");return field
    }
    func updateNSView(_ field:NSTextField,context:Context) {
        let changed=context.coordinator.parent.identity != identity
        context.coordinator.parent=self
        if field.stringValue != value {field.stringValue=value;field.currentEditor()?.string=value}
        if changed {field.window?.makeFirstResponder(field);field.selectText(nil)}
    }
    final class Coordinator:NSObject,NSTextFieldDelegate {
        var parent:EquationValueField
        init(_ parent:EquationValueField) {self.parent=parent}
        func controlTextDidChange(_ notification:Notification) {if let field=notification.object as? NSTextField {parent.value=field.stringValue}}
        func control(_ control:NSControl,textView:NSTextView,doCommandBy command:Selector)->Bool {
            if command == #selector(NSResponder.insertTab(_:)) {return parent.onNavigate(1)}
            if command == #selector(NSResponder.insertNewline(_:)) {if !parent.onNavigate(1) {parent.onFinish()};return true}
            if command == #selector(NSResponder.insertBacktab(_:)) {return parent.onNavigate(-1)}
            if command == #selector(NSResponder.cancelOperation(_:)) {parent.onFinish();return true}
            return false
        }
    }
}

nonisolated private struct MatrixBracket:Shape {
    let right:Bool
    func path(in rect:CGRect)->Path {
        let edge=right ? rect.maxX : rect.minX,tip=right ? rect.minX : rect.maxX
        var path=Path();path.move(to:CGPoint(x:tip,y:rect.minY));path.addLine(to:CGPoint(x:edge,y:rect.minY));path.addLine(to:CGPoint(x:edge,y:rect.maxY));path.addLine(to:CGPoint(x:tip,y:rect.maxY));return path
    }
}

private final class EquationValueTextField:NSTextField {
    override func viewDidMoveToWindow() {super.viewDidMoveToWindow();if window != nil {window?.makeFirstResponder(self);selectText(nil)}}
}
