import Foundation
import Testing
@testable import Naberius
@testable import NaberiusCore

@MainActor struct TemplateProofStateTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"]=="1"))
    func `catalog proof keeps the current document undo and selection intact`()async throws {
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let session=Session(supportDirectory:directory,preferences:UserDefaults(suiteName:UUID().uuidString))
        session.new();session.setAutomaticPreview(false)
        defer{session.autosaveForTestingCleanup();try? FileManager.default.removeItem(at:directory)}
        let before=session.document,selection=session.selectedNode,version=session.editVersion
        let state=TemplateProofState(directory:directory.appendingPathComponent("TemplateProofs"))
        await state.load(DocumentTemplate.builtins[0],enginePath:"")
        state.generate();await state.waitForTesting()
        #expect(state.proof?.status == .ready && state.pdf != nil)
        #expect(session.document==before && session.selectedNode==selection && session.editVersion==version && !session.undo.canUndo)
        state.cancel()
        await state.load(DocumentTemplate.builtins[1],enginePath:"")
        #expect(state.pdf==nil && state.proof==nil && state.template?.id==DocumentTemplate.builtins[1].id)
    }
    @Test func `cancel and template switches discard an earlier load`()async {
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:directory)}
        let state=TemplateProofState(directory:directory)
        let first=Task{await state.load(DocumentTemplate.builtins[0],enginePath:"")}
        await Task.yield()
        await state.load(DocumentTemplate.builtins[1],enginePath:"")
        await first.value
        #expect(state.template?.id==DocumentTemplate.builtins[1].id && !state.busy)
    }
}

@MainActor private final class FinalPDFGate {
    let events=AsyncStream<Void>.makeStream()
    private var pending:CheckedContinuation<Void,Never>?
    func resolve(_ store:TemplateProofStore,_ proof:TemplateProof)async->URL {
        await withCheckedContinuation{continuation in pending=continuation;events.continuation.yield(())}
        return await store.pdfURL(proof)
    }
    func release() {pending?.resume();pending=nil;events.continuation.finish()}
}
@MainActor struct TemplateProofPublicationTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"]=="1"),arguments:[false,true])
    func `a switch during final PDF resolution never publishes the previous proof`(_ generating:Bool)async throws {
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:directory)}
        let gate=FinalPDFGate(),state=TemplateProofState(directory:directory,resolvePDF:gate.resolve)
        let template=DocumentTemplate.builtins[0]
        let work:Task<Void,Never>
        if generating {
            await state.load(template,enginePath:"")
            work=try #require(state.generate())
        } else {
            let engine=try await TectonicRuntime.inspect(try #require(Composer.detectedEngine()))
            _=try await state.store.generate(template,engine:engine)
            work=Task{await state.load(template,enginePath:"")}
        }
        var events=gate.events.stream.makeAsyncIterator()
        _=await events.next()
        await state.load(DocumentTemplate.builtins[1],enginePath:"")
        gate.release();await work.value
        #expect(state.template?.id==DocumentTemplate.builtins[1].id)
        #expect(state.proof==nil && state.pdf==nil && !state.busy)
    }
}
