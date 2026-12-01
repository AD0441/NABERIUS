import AppKit
import SwiftUI
import Testing
@testable import Naberius
@testable import NaberiusCore

/// Actual native views, synthetic state; not physical interaction certification.
@MainActor struct RuntimeCatalogEvidenceTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_RUNTIME_CAPTURE_DIR"] != nil))
    func capture()async throws {
        _=NSApplication.shared
        let directory=URL(fileURLWithPath:try #require(ProcessInfo.processInfo.environment["NABERIUS_RUNTIME_CAPTURE_DIR"]))
        let session=Session(supportDirectory:directory.appendingPathComponent("ui-support"),preferences:UserDefaults(suiteName:UUID().uuidString))
        session.new();session.setAutomaticPreview(false)
        defer{session.autosaveForTestingCleanup()}
        let engine=try await TectonicRuntime.inspect(try #require(Composer.detectedEngine()))
        let template=DocumentTemplate.builtins.last!,store=TemplateProofStore(directory:session.support.appendingPathComponent("TemplateProofs"))
        let generated=try await store.generate(template,engine:engine);#expect(generated.status == .ready)
        try await render(CompositionSettings(session:session,enginePath:.constant(engine.url.path)),name:"composition",directory:directory,width:730,height:560)
        for (name,appearance) in [("proof-light",NSAppearance.Name.aqua),("proof-dark",.darkAqua)] {
            try await render(TemplateProofPanel(template:template,directory:session.support.appendingPathComponent("TemplateProofs")),name:name,directory:directory,width:490,height:550,appearance:appearance)
        }
        try await render(TemplateProofPanel(template:DocumentTemplate.builtins[1],directory:session.support.appendingPathComponent("TemplateProofs")),name:"proof-empty",directory:directory,width:490,height:230)
        if let fixture=ProcessInfo.processInfo.environment["NABERIUS_CATALOG_FIXTURE"] {
            let templates=try JSONDecoder().decode([DocumentTemplate].self,from:Data(contentsOf:URL(fileURLWithPath:fixture)))
            session.templates += templates
            let springer=try #require(templates.first{$0.name=="Springer Nature"}),cjs=try #require(templates.first{$0.name=="cjs-rcs-article"})
            _=try await store.generate(cjs,engine:engine)
            try await render(TemplateSettings(session:session,selectedTemplate:springer.id),name:"catalog-reference",directory:directory,width:730,height:600)
            try await render(TemplateProofPanel(template:cjs,directory:session.support.appendingPathComponent("TemplateProofs")),name:"proof-missing-class",directory:directory,width:490,height:360)
            try await render(HStack(spacing:24){VStack{TemplateMiniature(template:springer).frame(width:100,height:140);TemplateOriginLabel(template:springer)};VStack{TemplateMiniature(template:template).frame(width:100,height:140);TemplateOriginLabel(template:template)}},name:"preview-origins",directory:directory,width:540,height:230)
        }
    }
    private func render<V:View>(_ view:V,name:String,directory:URL,width:Double,height:Double,appearance:NSAppearance.Name = .aqua)async throws {
        let host=NSHostingView(rootView:view.frame(width:width-32,alignment:.topLeading).padding(16).frame(width:width,height:height,alignment:.topLeading).background(Color(nsColor:.windowBackgroundColor)))
        host.appearance=NSAppearance(named:appearance)
        let window=NSWindow(contentRect:NSRect(x:0,y:0,width:width,height:height),styleMask:[.borderless],backing:.buffered,defer:false)
        window.contentView=host;host.frame=NSRect(x:0,y:0,width:width,height:height)
        window.layoutIfNeeded();host.layoutSubtreeIfNeeded();try await Task.sleep(for:.milliseconds(800));window.layoutIfNeeded();host.layoutSubtreeIfNeeded()
        let rep=try #require(host.bitmapImageRepForCachingDisplay(in:host.bounds));host.cacheDisplay(in:host.bounds,to:rep)
        try #require(rep.representation(using:.png,properties:[:])).write(to:directory.appendingPathComponent(name+".png"))
    }
}
