import AppKit
import Foundation
import Testing
@testable import Naberius
@testable import NaberiusCore

@MainActor struct EquationLayoutSessionTests {
    private func make()->Session {
        let session=Session(supportDirectory:FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),preferences:UserDefaults(suiteName:UUID().uuidString))
        session.new();session.setAutomaticPreview(false)
        var equation=AcademicNode(.equation);equation.math.root=MathTerm("E=a+b+c+d+e+f+g+h+i")
        session.mutate(registerUndo:false){$0.insert(equation)}
        return session
    }
    private func cleanup(_ session:Session) {session.autosaveForTestingCleanup();try? FileManager.default.removeItem(at:session.support)}
    @Test func `distribution preserves UUID cursor references and has one undo redo`()throws {
        _=NSApplication.shared
        let session=make();defer{cleanup(session)}
        let original=try #require(session.document),id=original.nodes[0].id
        var reference=AcademicNode(.crossReference);reference.targetID=id
        session.mutate(registerUndo:false){$0.insert(reference);$0.cursor=Cursor(location:2,length:1)}
        let before=try #require(session.document),request=try #require(session.equationLayoutRequest(id)),plan=try #require(request.plans.first)
        session.undo.removeAllActions();session.undo.beginUndoGrouping()
        let selection=session.applyEquationLayout(plan.id,request:request)
        session.undo.endUndoGrouping()
        #expect(selection==plan.selection && session.document?.nodes[0].math.root==plan.result)
        #expect(session.document?.cursor==before.cursor && session.document?.nodes[0].id==id)
        #expect(session.document?.nodes[1].targetID==id && session.document?.schemaVersion==5)
        let roundtrip=try NabArchive.decode(NabArchive.encode(try #require(session.document)))
        #expect(roundtrip.nodes==session.document?.nodes)
        session.undo.undo()
        #expect(session.document?.nodes==before.nodes && !session.undo.canUndo)
        session.undo.redo()
        #expect(session.document?.nodes[0].math.root==plan.result)
    }
    @Test func `stale proposals never apply after editing or changing documents`()throws {
        let session=make();defer{cleanup(session)}
        let id=try #require(session.document?.nodes[0].id),request=try #require(session.equationLayoutRequest(id))
        session.mutate(registerUndo:false){$0.metadata.title="Another title"}
        let edited=session.document
        #expect(!session.isCurrent(request) && session.applyEquationLayout("aligned-2",request:request)==nil)
        #expect(session.document==edited)
        session.new()
        #expect(session.applyEquationLayout("aligned-2",request:request)==nil && session.document?.nodes.isEmpty==true)
    }
    @Test func `inline math must explicitly become a block before distributing`()throws {
        let session=make();defer{cleanup(session)}
        let id=try #require(session.document?.nodes[0].id)
        session.mutate(registerUndo:false){$0.nodes[0].inline=true}
        let inline=try #require(session.document?.nodes[0])
        #expect(session.equationLayoutRequest(id)==nil)
        session.undo.removeAllActions();session.undo.beginUndoGrouping()
        #expect(session.makeEquationBlock(id));session.undo.endUndoGrouping()
        #expect(session.document?.nodes[0].math==inline.math && session.document?.nodes[0].id==id)
        #expect(session.equationLayoutRequest(id) != nil)
        session.undo.undo()
        #expect(session.document?.nodes[0]==inline)
    }
}

@MainActor private final class WidthCompiler:DocumentCompiling {
    func engine()->URL? {URL(fileURLWithPath:"/synthetic")}
    func run(_ document:NabDocument,_ engine:URL,_ allowNetwork:Bool)async throws->Compilation {
        let pdf=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString+".pdf")
        return Compilation(pdf:pdf,log:"Synthetic width record",engine:engine,completedAt:Date(),elapsed:0,
            equationWidths:Dictionary(uniqueKeysWithValues:document.nodes.filter{$0.kind == .equation}.map{($0.id,EquationWidth(naturalPT:450,availablePT:180))}),
            synchronization:PDFSynchronization(documentID:document.id,pdf:pdf,sources:[:]))
    }
}
@MainActor struct EquationMeasuredWidthTests {
    @Test func `only a current full document PDF supplies exact width`()async throws {
        let session=Session(supportDirectory:FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),compilationService:WidthCompiler(),preferences:UserDefaults(suiteName:UUID().uuidString))
        session.new();session.setAutomaticPreview(false)
        defer{session.autosaveForTestingCleanup();try? FileManager.default.removeItem(at:session.support)}
        let node=AcademicNode(.equation);session.mutate(registerUndo:false){$0.insert(node)}
        #expect(session.equationWidthContext(node)?.measured==nil)
        session.compile(presentProof:false);await session.waitForPreviewForTesting()
        #expect(session.equationWidthContext(node)?.measured?.naturalPT==450)
        #expect(session.equationWidthContext(node)?.availablePT==180)
        session.mutate(registerUndo:false){$0.template.fontSize=14}
        #expect(session.equationWidthContext(node)?.measured==nil)
        #expect(session.equationWidthContext(node)?.fontSize==14)
        session.new()
        #expect(session.equationWidthContext(node)?.measured==nil)
    }
}
