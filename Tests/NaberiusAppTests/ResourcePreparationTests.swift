import Foundation
import Testing
@testable import NaberiusCore
@testable import Naberius

@MainActor
private final class ResourceCompiler: DocumentCompiling {
    var prepared: [NabDocument] = []
    var requests: [NabDocument] = []
    var delay = 0.0
    var failure: CompositionFailure?
    let pdf = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".pdf")
    func engine() -> URL? { URL(fileURLWithPath: "/synthetic") }
    func prepareResources(_ document: NabDocument, _ engine: URL) async throws {
        prepared.append(document)
        if delay > 0 { try await Task.sleep(for: .seconds(delay)) }
        if let failure { throw failure }
    }
    func run(_ document: NabDocument, _ engine: URL, _ allowNetwork: Bool) async throws -> Compilation {
        #expect(!allowNetwork)
        requests.append(document)
        return Compilation(pdf: pdf, log: "offline", engine: engine, completedAt: Date(), elapsed: 0)
    }
}

@MainActor
struct ResourcePreparationTests {
    private func session(_ compiler: ResourceCompiler) -> Session {
        let result = Session(
            supportDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),
            compilationService: compiler,
            preferences: UserDefaults(suiteName: UUID().uuidString))
        result.new()
        result.setAutomaticPreview(false)
        return result
    }
    private func cleanup(_ session: Session) {
        session.autosaveForTestingCleanup()
        try? FileManager.default.removeItem(at: session.support)
    }
    private var missingFont: CompositionFailure {
        CompositionFailure(summary: "Missing font", log: #"Could not locate a virtual/physical font for TFM "zptmcm7v"."#,
                           engine: URL(fileURLWithPath: "/synthetic"))
    }

    @Test func `preparation verifies offline and retains document mode and history`() async throws {
        let compiler = ResourceCompiler()
        let session = session(compiler)
        defer { cleanup(session) }
        session.failedComposition = missingFont
        session.error = missingFont.summary
        #expect(session.canPrepareResources)
        session.showResourcePreparation()
        #expect(session.sheet == .resources)
        #expect(session.error == nil)
        let original = try #require(session.document)
        session.prepareLaTeXResources()
        session.prepareLaTeXResources()
        await session.waitForPreviewForTesting()
        #expect(compiler.prepared == [original])
        #expect(compiler.requests == [original])
        #expect(session.document == original)
        #expect(session.editorMode == .writing)
        #expect(session.resourceMessage?.contains("sin conexión") == true)
        #expect(session.failedComposition == nil)
        #expect(!session.compiling && !session.preparingResources)
    }

    @Test func `failed preparation retains the last PDF and allows another explicit attempt`() async {
        let compiler = ResourceCompiler()
        let session = session(compiler)
        defer { cleanup(session) }
        session.compile(presentProof: false)
        await session.waitForPreviewForTesting()
        let proof = session.previewURL
        compiler.failure = missingFont
        session.prepareLaTeXResources()
        await session.waitForPreviewForTesting()
        #expect(session.previewURL == proof)
        #expect(session.error != nil && session.canPrepareResources)
        #expect(compiler.requests.count == 1)
        compiler.failure = nil
        session.prepareLaTeXResources()
        await session.waitForPreviewForTesting()
        #expect(compiler.requests.count == 2)
        #expect(session.error == nil && session.previewIssue == nil)
    }

    @Test func `edits during preparation remain pending and cancellation isolates documents`() async throws {
        let compiler = ResourceCompiler()
        compiler.delay = 0.05
        let session = session(compiler)
        defer { cleanup(session) }
        session.prepareLaTeXResources()
        await Task.yield()
        session.mutate(registerUndo: false) { $0.blocks = [Block("Updated while preparing")] }
        await session.waitForPreviewForTesting()
        #expect(session.proofNeedsUpdate)
        #expect(compiler.requests.first?.blocks.first?.text != "Updated while preparing")
        session.prepareLaTeXResources()
        await Task.yield()
        session.new()
        try await Task.sleep(for: .seconds(0.07))
        #expect(session.previewURL == nil && session.resourceMessage == nil)
        #expect(!session.compiling && !session.preparingResources)
    }
}
