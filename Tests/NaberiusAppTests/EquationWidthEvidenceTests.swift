import AppKit
import SwiftUI
import Testing
@testable import Naberius
@testable import NaberiusCore

/// Development render fixtures. They do not automate a physical popover or keyboard.
@MainActor struct EquationWidthEvidenceTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_WIDTH_CAPTURE_DIR"] != nil))
    func capture()async throws {
        _=NSApplication.shared
        let directory=URL(fileURLWithPath:try #require(ProcessInfo.processInfo.environment["NABERIUS_WIDTH_CAPTURE_DIR"]))
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        let preferences=try #require(UserDefaults(suiteName:UUID().uuidString))
        let session=Session(supportDirectory:directory.appendingPathComponent("support"),preferences:preferences)
        session.new();session.setAutomaticPreview(false)
        defer{session.autosaveForTestingCleanup()}
        var equation=AcademicNode(.equation);equation.math.root=MathTerm("E=a+b+c+d+e+f+g+h+i+j+k+l+m+n+o+p+q+r")
        session.mutate(registerUndo:false){$0.template=DocumentTemplate.builtins.last!;$0.insert(equation)}
        let id=equation.id
        for (name,appearance) in [("wide-light",NSAppearance.Name.aqua),("wide-dark",.darkAqua)] {
            try await render(EquationEditorView(session:session,nodeID:id,finish:{}),name:name,directory:directory,width:570,height:590,appearance:appearance)
        }
        let request=try #require(session.equationLayoutRequest(id))
        for (name,appearance) in [("options-light",NSAppearance.Name.aqua),("options-dark",.darkAqua)] {
            try await render(EquationLineOptions(session:session,request:request,selectedPlan:"aligned-3",finish:{_ in}),name:name,directory:directory,width:520,height:395,appearance:appearance)
        }
        session.mutate(registerUndo:false){$0.metadata.title="Edited after opening options"}
        try await render(EquationLineOptions(session:session,request:request,finish:{_ in}),name:"options-stale",directory:directory,width:520,height:435)
        session.mutate(registerUndo:false){$0.nodes[0].math.root=MathTerm(kind:.matrix)}
        try await render(EquationLineOptions(session:session,request:try #require(session.equationLayoutRequest(id)),finish:{_ in}),name:"options-no-split",directory:directory,width:520,height:230)
        session.mutate(registerUndo:false){$0.nodes[0].math.root=MathTerm("x+1");$0.nodes[0].inline=true}
        try await render(EquationEditorView(session:session,nodeID:id,finish:{}),name:"inline-fit",directory:directory,width:570,height:590)
        var fraction=MathTerm(kind:.fraction);fraction.children=[MathTerm(String(repeating:"abcdefgh",count:5)),MathTerm("2")]
        var long=MathTerm(kind:.sequence);long.children=[MathTerm("E="),fraction,MathTerm("+a+b+c+d")]
        session.mutate(registerUndo:false){$0.nodes[0].inline=false;$0.nodes[0].math.root=long}
        try await render(EquationLineOptions(session:session,request:try #require(session.equationLayoutRequest(id)),finish:{_ in}),name:"options-still-wide",directory:directory,width:520,height:395)
        session.mutate(registerUndo:false){$0.nodes[0].math.root=equation.math.root}
        session.compile(presentProof:false);await session.waitForPreviewForTesting()
        #expect(!session.proofNeedsUpdate)
        try await render(EquationEditorView(session:session,nodeID:id,finish:{}),name:"measured-width",directory:directory,width:570,height:590)
    }
    private func render<V:View>(_ view:V,name:String,directory:URL,width:Double,height:Double,appearance:NSAppearance.Name = .aqua)async throws {
        let host=NSHostingView(rootView:view.background(Color(nsColor:.windowBackgroundColor)))
        host.appearance=NSAppearance(named:appearance)
        let window=NSWindow(contentRect:NSRect(x:0,y:0,width:width,height:height),styleMask:[.borderless],backing:.buffered,defer:false)
        window.contentView=host;host.frame=NSRect(x:0,y:0,width:width,height:height)
        window.layoutIfNeeded();host.layoutSubtreeIfNeeded()
        try await Task.sleep(for:.milliseconds(700))
        window.layoutIfNeeded();host.layoutSubtreeIfNeeded()
        let rep=try #require(host.bitmapImageRepForCachingDisplay(in:host.bounds))
        host.cacheDisplay(in:host.bounds,to:rep)
        try #require(rep.representation(using:.png,properties:[:])).write(to:directory.appendingPathComponent(name+".png"))
    }
}
