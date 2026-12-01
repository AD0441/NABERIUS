import AppKit
import Foundation
import Testing
@testable import NaberiusCore
@testable import Naberius

@MainActor
private final class ReviewCompiler:DocumentCompiling {
    var failure=false
    var delay=0.0
    let pdf=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString+".pdf")
    func engine()->URL? {URL(fileURLWithPath:"/synthetic")}
    func run(_ document:NabDocument,_ engine:URL,_ allowNetwork:Bool)async throws->Compilation {
        #expect(!allowNetwork)
        if delay>0 {try await Task.sleep(for:.seconds(delay))}
        let finding=ReviewDiagnostic(id:"overflow",title:"Overflow",detail:"Synthetic",target:.block(document.blocks[0].id))
        if failure {throw CompositionFailure(summary:"Synthetic failure",log:"Failure",engine:engine,diagnostics:[finding])}
        return Compilation(pdf:pdf,log:"Synthetic log",engine:engine,completedAt:Date(),elapsed:0,diagnostics:[finding])
    }
}

@MainActor
struct DocumentReviewSessionTests {
    private func make(_ compiler:ReviewCompiler)->Session {
        let session=Session(supportDirectory:FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),compilationService:compiler,preferences:UserDefaults(suiteName:UUID().uuidString))
        session.new();session.setAutomaticPreview(false)
        return session
    }
    private func cleanup(_ session:Session) {
        session.autosaveForTestingCleanup();session.resetReview()
        try? FileManager.default.removeItem(at:session.support)
    }
    @Test func `a broken reference selects its actual native attachment and becomes stale on edit`()async throws {
        _=NSApplication.shared
        let session=make(ReviewCompiler());defer{cleanup(session)}
        let broken=AcademicNode(.crossReference)
        session.mutate(registerUndo:false){document in
            document.blocks=[Block("Before ")];document.blocks[0].runs.append(TextRun("ref",nodeID:broken.id));document.blocks[0].runs.append(TextRun(" After"));document.nodes=[broken]
        }
        let editor=NativeTextView(frame:NSRect(x:0,y:0,width:600,height:800))
        editor.textStorage?.setAttributedString(RichText.attributed(try #require(session.document),citations:CitationOutput()))
        session.editor=editor
        session.showDocumentReview();await session.waitForReviewForTesting()
        let finding=try #require(session.review?.findings.first)
        session.locateReviewFinding(finding)
        #expect(session.selectedNode==broken.id && session.inspector && session.showReview)
        let selected=editor.selectedRange()
        #expect(editor.attributedString().attribute(NSAttributedString.Key("nab.node"),at:selected.location,effectiveRange:nil) as? String==broken.id.uuidString)
        session.mutate(registerUndo:false){$0.nodes[0].targetID=$0.blocks[0].id}
        #expect(session.reviewIsStale)
        session.selectedNode=nil
        session.locateReviewFinding(finding)
        #expect(session.selectedNode==nil)
        session.mutate(registerUndo:false){$0.blocks[0].style = .heading1}
        session.refreshReview();await session.waitForReviewForTesting()
        #expect(session.review?.findings.isEmpty==true && !session.reviewIsStale)
    }
    @Test func `review edits the signaled reference without changing its identity or another document`()async throws {
        let session=make(ReviewCompiler());defer{cleanup(session)}
        var reference=Reference();reference.title="A complete title"
        session.mutate(registerUndo:false){$0.references=[reference]}
        session.showDocumentReview();await session.waitForReviewForTesting()
        let finding=try #require(session.review?.findings.first)
        session.locateReviewFinding(finding)
        let request=try #require(session.reviewReference)
        #expect(request.reference.id==reference.id)
        reference.container="Journal"
        session.saveReviewReference(reference,documentID:request.documentID)
        await session.waitForReviewForTesting()
        #expect(session.document?.references==[reference] && session.review?.findings.isEmpty==true)
        #expect(session.showReview && session.reviewReference==nil)
        session.new()
        session.saveReviewReference(reference,documentID:request.documentID)
        #expect(session.document?.references.isEmpty==true && session.reviewReference==nil)
    }
    @Test func `failed composition keeps the previous PDF and records versioned diagnostics`()async throws {
        let compiler=ReviewCompiler()
        let subject=make(compiler);defer{cleanup(subject)}
        subject.compile(presentProof:false);await subject.waitForPreviewForTesting()
        let pdf=try #require(subject.previewURL)
        let successVersion=try #require(subject.compositionReview?.version)
        subject.mutate(registerUndo:false){$0.metadata.title="Changed"}
        #expect(subject.compositionReviewIsStale)
        compiler.failure=true
        let before=subject.document
        subject.compile(presentProof:false);await subject.waitForPreviewForTesting()
        #expect(subject.previewURL==pdf && subject.document==before)
        #expect(subject.compositionReview?.version != successVersion)
        #expect(subject.compositionReview?.findings.first?.id=="overflow")
        #expect(subject.compositionReview?.findings.contains(where:{$0.severity == .error})==true)
        #expect(!subject.compositionReviewIsStale && subject.proofNeedsUpdate)
        subject.restore(try #require(before),title:"Undo")
        #expect(subject.compositionReviewIsStale)
    }
    @Test func `changing documents cancels review and composition results`()async throws {
        let compiler=ReviewCompiler();compiler.delay=0.05
        let session=make(compiler);defer{cleanup(session)}
        session.showDocumentReview()
        session.compile(presentProof:false)
        await Task.yield()
        session.new()
        try await Task.sleep(for:.seconds(0.07))
        #expect(session.review==nil && session.compositionReview==nil && !session.showReview)
        #expect(session.previewURL==nil)
    }
    @Test func `a composition completed after editing keeps its original version`()async throws {
        let compiler=ReviewCompiler();compiler.delay=0.03
        let session=make(compiler);defer{cleanup(session)}
        session.compile(presentProof:false)
        session.mutate(registerUndo:false){$0.metadata.title="Edited while compiling"}
        await session.waitForPreviewForTesting()
        #expect(session.compositionReviewIsStale && session.proofNeedsUpdate)
        let finding=try #require(session.compositionReview?.findings.first)
        session.selectedBlock=nil
        session.locateReviewFinding(finding,fromComposition:true)
        #expect(session.selectedBlock==nil)
    }
}
