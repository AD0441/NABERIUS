import AppKit
import SwiftUI
import Testing
@testable import Naberius
@testable import NaberiusCore

/// Opt-in native render evidence. This is not physical screen/keyboard automation.
@MainActor
struct ReviewCaptureTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_REVIEW_CAPTURE_DIR"] != nil))
    func capture()async throws {
        _=NSApplication.shared
        let directory=URL(fileURLWithPath:try #require(ProcessInfo.processInfo.environment["NABERIUS_REVIEW_CAPTURE_DIR"]),isDirectory:true)
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        let suite="ReviewCapture-"+UUID().uuidString
        let preferences=try #require(UserDefaults(suiteName:suite))
        let session=Session(supportDirectory:directory.appendingPathComponent("capture-support"),preferences:preferences)
        session.new();session.setAutomaticPreview(false)
        defer {session.autosaveForTestingCleanup();preferences.removePersistentDomain(forName:suite)}
        let broken=AcademicNode(.crossReference)
        session.mutate(registerUndo:false){d in d.blocks=[Block()];d.blocks[0].runs=[TextRun("Ref",nodeID:broken.id)];d.nodes=[broken]}
        session.showDocumentReview();await session.waitForReviewForTesting()
        for (name,appearance) in [("panel-light",NSAppearance.Name.aqua),("panel-dark",NSAppearance.Name.darkAqua)] {
            try await render(DocumentReviewView(session:session),name:name,directory:directory,width:715,height:300,appearance:appearance)
        }
        for (name,width,height,mode) in [("workspace-minimum",940.0,640.0,EditorMode.writing),("workspace-combined",1280.0,850.0,EditorMode.combined)] {
            session.setEditorMode(mode)
            try await render(RootView(session:session),name:name,directory:directory,width:width,height:height)
        }
        session.mutate(registerUndo:false){d in d.blocks=[Block("A paragraph in the capture fixture")];d.nodes=[]}
        session.refreshReview();await session.waitForReviewForTesting()
        let document=try #require(session.document)
        let located=ReviewDiagnostic(id:"capture-overflow",title:L10n.text("Contenido que desborda"),detail:L10n.text("LaTeX detectó contenido que excede el espacio disponible. Revisa el ancho de texto, tabla o fórmula en el PDF."),target:.block(document.blocks[0].id),evidence:"warning: naberius-source-fixture/\(document.blocks[0].id).tex:2: Overfull \\hbox (10pt too wide)")
        let unlocated=ReviewDiagnostic(id:"capture-template",title:L10n.text("Referencia o cita sin resolver en LaTeX"),detail:L10n.text("Comprueba el destino o los datos bibliográficos. Consulta el registro si el aviso procede de la plantilla."),evidence:"warning: main.tex:9: Reference `publisher-label' undefined")
        let log="Synthetic capture fixture, not a real compilation.\n"+located.evidence+"\n"+unlocated.evidence
        session.compositionReview=CompositionReview(documentID:document.id,version:session.editVersion,findings:[located,unlocated],log:log)
        try await render(DocumentReviewView(session:session),name:"composition-located",directory:directory,width:715,height:300)
        session.compositionReview=CompositionReview(documentID:document.id,version:session.editVersion,findings:[unlocated,located],log:log)
        try await render(DocumentReviewView(session:session),name:"composition-unlocated",directory:directory,width:715,height:300)
        session.mutate(registerUndo:false){$0.metadata.title="Edited after the fixture composition"}
        try await render(DocumentReviewView(session:session),name:"stale",directory:directory,width:715,height:300)
        var reference=Reference();reference.title="Una referencia por completar";reference.authors="Instituto de Investigación";reference.year="2026"
        session.mutate(registerUndo:false){$0.references=[reference]}
        session.refreshReview();await session.waitForReviewForTesting()
        try await render(DocumentReviewView(session:session),name:"reference-context",directory:directory,width:715,height:300)
        let finding=try #require(session.review?.findings.first)
        session.locateReviewFinding(finding)
        let request=try #require(session.reviewReference)
        #expect(request.reference.id==reference.id)
        // Render the actual form with the request produced by the navigation action.
        // The image shows the form only, not an attached native sheet interaction.
        try await render(ReferenceForm(reference:request.reference){session.saveReviewReference($0,documentID:request.documentID)},name:"reference-form",directory:directory,width:610,height:630)
        session.reviewReference=nil
    }
    private func render<V:View>(_ view:V,name:String,directory:URL,width:Double,height:Double,appearance:NSAppearance.Name = .aqua)async throws {
        let host=NSHostingView(rootView:view.background(Color(nsColor:.windowBackgroundColor)))
        host.appearance=NSAppearance(named:appearance)
        let window=NSWindow(contentRect:NSRect(x:0,y:0,width:width,height:height),styleMask:[.borderless],backing:.buffered,defer:false)
        window.contentView=host;host.frame=NSRect(x:0,y:0,width:width,height:height)
        window.layoutIfNeeded();host.layoutSubtreeIfNeeded()
        try await Task.sleep(for:.milliseconds(150))
        window.layoutIfNeeded();host.layoutSubtreeIfNeeded()
        let rep=try #require(host.bitmapImageRepForCachingDisplay(in:host.bounds))
        host.cacheDisplay(in:host.bounds,to:rep)
        try #require(rep.representation(using:.png,properties:[:])).write(to:directory.appendingPathComponent(name+".png"))
    }
}
