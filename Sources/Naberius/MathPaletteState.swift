import Foundation
import Observation
import NaberiusCore

@Observable final class MathPaletteState {
    private let preferences:UserDefaults
    private(set) var favorites:[String]
    private(set) var recent:[String]
    init(preferences:UserDefaults) {
        self.preferences=preferences
        func valid(_ key:String)->[String] {
            var seen=Set<String>()
            return (preferences.stringArray(forKey:key) ?? []).filter{MathTools.tool($0) != nil && seen.insert($0).inserted}.prefix(key=="mathToolRecent" ? 12 : MathTools.all.count).map{$0}
        }
        favorites=valid("mathToolFavorites");recent=valid("mathToolRecent")
    }
    func toggleFavorite(_ id:String) {
        guard MathTools.tool(id) != nil else{return}
        if favorites.contains(id) {favorites.removeAll{$0==id}} else {favorites.append(id)}
        preferences.set(favorites,forKey:"mathToolFavorites")
    }
    func recordUse(_ id:String) {
        guard MathTools.tool(id) != nil else{return}
        recent.removeAll{$0==id};recent.insert(id,at:0);recent=Array(recent.prefix(12))
        preferences.set(recent,forKey:"mathToolRecent")
    }
}
extension Session {
    func insertMathTool(_ id:String,equationID:UUID,path:[Int])->[Int]? {
        guard let node=document?.nodes.first(where:{$0.id==equationID && $0.kind == .equation}),let tool=MathTools.tool(id) else{return nil}
        do {
            let insertion=try tool.applying(to:node.math.root,at:path)
            if insertion.root != node.math.root,!updateEquation(equationID,root:insertion.root) {return nil}
            mathPalette.recordUse(id)
            return insertion.selection
        } catch {self.error=error.localizedDescription;return nil}
    }
}
