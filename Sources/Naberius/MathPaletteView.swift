import SwiftUI
import NaberiusCore

struct MathPaletteView:View {
    let state:MathPaletteState
    let insert:(String)->Void
    @Environment(\.dismiss) private var dismiss
    @State private var query=""
    @State private var category:MathToolCategory?
    @State private var scope=Scope.all
    @State private var selection:String?
    @FocusState private var searching:Bool
    enum Scope:CaseIterable {case all,favorites,recent
        var label:String {switch self {case .all:L10n.text("Todos");case .favorites:L10n.text("Favoritos");case .recent:L10n.text("Recientes")}}
    }
    init(state:MathPaletteState,query:String="",category:MathToolCategory?=nil,scope:Scope = .all,insert:@escaping(String)->Void) {
        self.state=state;self.insert=insert
        _query=State(initialValue:query);_category=State(initialValue:category);_scope=State(initialValue:scope)
    }
    private var results:[MathTool] {
        let matches=MathTools.search(query,category:category)
        switch scope {
        case .all:return matches
        case .favorites:return matches.filter{state.favorites.contains($0.id)}
        case .recent:return state.recent.compactMap{id in matches.first{$0.id==id}}
        }
    }
    var body:some View {
        VStack(alignment:.leading,spacing:12) {
            Text(L10n.text("Símbolos y fragmentos")).font(.headline)
            TextField(L10n.text("Buscar nombre, símbolo o comando"),text:$query).textFieldStyle(.roundedBorder).focused($searching)
            HStack {
                Picker(L10n.text("Mostrar"),selection:$scope){ForEach(Scope.allCases,id:\.self){Text($0.label).tag($0)}}.pickerStyle(.segmented)
                Picker(L10n.text("Categoría"),selection:$category){Text(L10n.text("Todas las categorías")).tag(Optional<MathToolCategory>.none);ForEach(MathToolCategory.allCases,id:\.self){Text($0.label).tag(Optional($0))}}.labelsHidden().frame(width:155)
            }
            if results.isEmpty {
                ContentUnavailableView(L10n.text("Sin resultados"),systemImage:"magnifyingglass",description:Text(L10n.text("Prueba otro nombre o categoría. Los favoritos se añaden con la estrella.")))
            } else {
                List(selection:$selection){ForEach(results){tool in
                    HStack(spacing:12) {
                        Text(tool.preview).font(.system(size:20,design:.serif)).frame(width:68)
                        VStack(alignment:.leading,spacing:2){Text(tool.name);Text(tool.category.label).font(.caption).foregroundStyle(.secondary)}
                        Spacer()
                        Button {state.toggleFavorite(tool.id)} label:{Image(systemName:state.favorites.contains(tool.id) ? "star.fill" : "star")}.buttonStyle(.borderless).help(L10n.text("Añadir o quitar de favoritos")).accessibilityLabel(L10n.format("Favorito: %@",tool.name))
                    }.padding(.vertical,3).tag(tool.id).accessibilityAction(named:L10n.text("Insertar en parte activa")){choose(tool.id)}
                }}.listStyle(.inset)
            }
            if let tool=results.first(where:{$0.id==selection}) {Text(tool.detail).font(.caption).foregroundStyle(.secondary).frame(height:30,alignment:.topLeading)}
            HStack {Button(L10n.text("Cerrar")){dismiss()}.keyboardShortcut(.escape,modifiers:[]);Spacer();Button(L10n.text("Insertar en parte activa")){choose()}.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction).disabled(results.isEmpty)}
        }.padding(16).frame(width:490,height:400).tint(Brand.accent)
        .onAppear{selection=results.first?.id;searching=true}
        .onChange(of:query){_,_ in selection=results.first?.id}
        .onChange(of:category){_,_ in selection=results.first?.id}
        .onChange(of:scope){_,_ in selection=results.first?.id}
    }
    private func choose(_ id:String?=nil) {
        guard let tool=results.first(where:{$0.id==(id ?? selection)}) ?? results.first else{return}
        insert(tool.id);dismiss()
    }
}
