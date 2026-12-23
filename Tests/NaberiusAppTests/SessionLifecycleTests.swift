import AppKit
import Testing
@testable import Naberius
@testable import NaberiusCore

@MainActor struct SessionLifecycleTests {
    private func make()->Session {
        let session=Session(supportDirectory:FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),preferences:UserDefaults(suiteName:UUID().uuidString))
        session.new();session.setAutomaticPreview(false)
        return session
    }
    private func cleanup(_ session:Session) {
        session.autosaveForTestingCleanup()
        try? FileManager.default.removeItem(at:session.support)
    }
    @Test func supersededCitationWorkDoesNotPresentAnError()async throws {
        let session=make();defer{cleanup(session)}
        let first=session.refreshCitations()
        let second=session.refreshCitations()
        await first?.value;await second?.value
        #expect(session.error==nil)
        let pending=session.refreshCitations()
        session.goHome();await pending?.value
        try await session.finishRecovery()
        #expect(session.error==nil)
        #expect(session.document==nil)
    }
    @Test func openingCheckpointCreatesOnlyTheIntendedRecoveryDocuments()async throws {
        let session=make();defer{cleanup(session)}
        let original=try #require(session.document),store=CheckpointStore(directory:session.support.appendingPathComponent("History"))
        let entry=try await store.save(original,name:"Borrador")
        let copy=try await store.document(entry)
        session.mutate{$0.blocks=[Block("Trabajo actual conservado")]}
        session.openCheckpoint(copy)
        try await session.finishRecovery()
        let recovery=session.support.appendingPathComponent("Recovery")
        let ids=try FileManager.default.contentsOfDirectory(at:recovery,includingPropertiesForKeys:nil)
            .filter{$0.pathExtension=="nab"}.compactMap{UUID(uuidString:$0.deletingPathExtension().lastPathComponent)}
        #expect(Set(ids)==Set([original.id,copy.id]))
        let saved=try await DocumentDisk().readRecovery(recovery.appendingPathComponent(original.id.uuidString+".nab"))
        #expect(saved.blocks[0].text=="Trabajo actual conservado")
    }
    @Test func leavingForHomeWaitsForRecoveryAndPropagatesDiskFailure()async throws {
        let session=make();defer{cleanup(session)}
        let original=try #require(session.document)
        session.mutate{$0.blocks=[Block(String(repeating:"Trabajo pendiente. ",count:5000))]}
        let expected=try #require(session.document?.blocks)
        session.goHome()
        try await session.finishRecovery()
        let url=session.support.appendingPathComponent("Recovery").appendingPathComponent(original.id.uuidString+".nab")
        #expect(try await DocumentDisk().readRecovery(url).blocks==expected)
        // A file where a recovery directory should be must not be treated as durable.
        let blocked=make();defer{cleanup(blocked)}
        try await blocked.finishRecovery()
        let directory=blocked.support.appendingPathComponent("Recovery")
        try FileManager.default.removeItem(at:directory)
        try Data("blocked".utf8).write(to:directory)
        blocked.mutate{$0.blocks=[Block("No se puede persistir")]}
        let blockedID=try #require(blocked.document?.id)
        blocked.goHome()
        await #expect(throws:(any Error).self){try await blocked.finishRecovery()}
        try FileManager.default.removeItem(at:directory)
        try await blocked.finishRecovery()
        let repaired=directory.appendingPathComponent(blockedID.uuidString+".nab")
        #expect(try await DocumentDisk().readRecovery(repaired).blocks[0].text=="No se puede persistir")
    }
    @Test func terminationFromHomeDefersUntilRecoveryFinishes()async throws {
        _=NSApplication.shared
        let session=make();defer{cleanup(session)}
        session.mutate{$0.blocks=[Block("Última edición antes de salir")]}
        let id=try #require(session.document?.id)
        session.goHome()
        let delegate=AppDelegate();delegate.session=session
        var allowed=false
        #expect(delegate.requestTermination{allowed=$0} == .terminateLater)
        await delegate.terminationTask?.value
        #expect(allowed)
        let url=session.support.appendingPathComponent("Recovery").appendingPathComponent(id.uuidString+".nab")
        #expect(try await DocumentDisk().readRecovery(url).blocks[0].text=="Última edición antes de salir")
    }
}
