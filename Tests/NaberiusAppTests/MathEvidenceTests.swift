import AppKit
import SwiftUI
import Testing
@testable import Naberius
@testable import NaberiusCore

/// Native render fixtures, not screen-control or keyboard certification.
@MainActor struct MathEvidenceTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_MATH_CAPTURE_DIR"] != nil))
    func capture()async throws {
        _=NSApplication.shared
        let directory=URL(fileURLWithPath:try #require(ProcessInfo.processInfo.environment["NABERIUS_MATH_CAPTURE_DIR"]))
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        let suite=UUID().uuidString,preferences=try #require(UserDefaults(suiteName:suite))
        let session=Session(supportDirectory:directory.appendingPathComponent("support"),preferences:preferences)
        session.new();session.automaticPreview=false
        defer {session.autosaveForTestingCleanup();preferences.removePersistentDomain(forName:suite)}
        var node=AcademicNode(.equation)
        node.math.root=try #require(MathTools.tool("fraction-root")).applying(to:MathTerm("x+1"),at:[]).root
        session.mutate(registerUndo:false){$0.insert(node)}
        for (name,appearance) in [("equation-light",NSAppearance.Name.aqua),("equation-dark",.darkAqua)] {
            try await render(EquationEditorView(session:session,nodeID:node.id,finish:{}),name:name,directory:directory,width:570,height:590,appearance:appearance)
        }
        if Composer.detectedEngine() != nil {
            session.renderEquation(node.id);await session.waitForEquationForTesting()
            #expect(session.equationImages[try #require(session.document?.nodes[0].math)] != nil)
            let current=try #require(session.document?.nodes[0])
            try await render(EquationPreviewSection(session:session,node:current,mode:.constant(1)),name:"proof-latex",directory:directory,width:534,height:170)
        }
        try await render(MathPaletteView(state:session.mathPalette,insert:{_ in}),name:"palette-all",directory:directory,width:490,height:400)
        try await render(MathPaletteView(state:session.mathPalette,query:"fraccion",category:.recipes,insert:{_ in}),name:"palette-search",directory:directory,width:490,height:400)
        try await render(MathPaletteView(state:session.mathPalette,query:"sin coincidencia",insert:{_ in}),name:"palette-empty",directory:directory,width:490,height:400)
        session.mathPalette.toggleFavorite("symbol-α");session.mathPalette.toggleFavorite("identity-3")
        try await render(MathPaletteView(state:session.mathPalette,scope:.favorites,insert:{_ in}),name:"palette-favorites",directory:directory,width:490,height:400,appearance:.darkAqua)
        session.mutate(registerUndo:false){$0.nodes[0].math.root=MathTerm("\\input{archivo}")}
        try await render(EquationEditorView(session:session,nodeID:node.id,finish:{}),name:"equation-unsupported",directory:directory,width:570,height:590)
        let renderer=QuickMathRenderer()
        var values:[Double]=[]
        for index in 0..<50 {
            let clock=ContinuousClock.now
            _=await renderer.render(latex:"\\frac{\\sqrt{x+\(index)}}{2}")
            let d=clock.duration(to:.now).components
            values.append(Double(d.seconds)*1000+Double(d.attoseconds)/1e15)
        }
        let sorted=values.sorted(),cache=await renderer.statistics()
        let report:[String:Any] = ["samples":50,"p50Milliseconds":sorted[25],"p95Milliseconds":sorted[47],"maxMilliseconds":sorted.last!,"cacheEntries":cache.entries,"cacheEncodedBytes":cache.bytes,"scope":"Debug native rendering, encoded PNG, warm font; not UI typing or energy"]
        try JSONSerialization.data(withJSONObject:report,options:[.prettyPrinted,.sortedKeys]).write(to:directory.appendingPathComponent("benchmark.json"))
    }
    private func render<V:View>(_ view:V,name:String,directory:URL,width:Double,height:Double,appearance:NSAppearance.Name = .aqua)async throws {
        let host=NSHostingView(rootView:view.background(Color(nsColor:.windowBackgroundColor)))
        host.appearance=NSAppearance(named:appearance)
        let window=NSWindow(contentRect:NSRect(x:0,y:0,width:width,height:height),styleMask:[.borderless],backing:.buffered,defer:false)
        window.contentView=host;host.frame=NSRect(x:0,y:0,width:width,height:height)
        window.layoutIfNeeded();host.layoutSubtreeIfNeeded()
        try await Task.sleep(for:.milliseconds(500))
        window.layoutIfNeeded();host.layoutSubtreeIfNeeded()
        let rep=try #require(host.bitmapImageRepForCachingDisplay(in:host.bounds))
        host.cacheDisplay(in:host.bounds,to:rep)
        try #require(rep.representation(using:.png,properties:[:])).write(to:directory.appendingPathComponent(name+".png"))
    }
}
