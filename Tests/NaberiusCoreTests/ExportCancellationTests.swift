import Foundation
import Testing
@testable import NaberiusCore

struct ExportCancellationTests {
    @Test func cancelledMarkdownDoesNotLeaveAnExportFolder()async throws {
        let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:folder)}
        let export=try MarkdownExport(NabDocument.example)
        let task=Task {
            withUnsafeCurrentTask{$0?.cancel()}
            try export.write(to:folder,references:[])
        }
        await #expect(throws:CancellationError.self){try await task.value}
        #expect(FileManager.default.fileExists(atPath:folder.path)==false)
    }
    @Test func cancelledArchiveKeepsTheExistingDestination()async throws {
        let prepared=try await EditorialExport.prepare(NabDocument.example)
        let destination=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString+".zip")
        let original=Data("destination owned by the user".utf8)
        try original.write(to:destination)
        defer{try? FileManager.default.removeItem(at:destination)}
        let task=Task {
            withUnsafeCurrentTask{$0?.cancel()}
            try await prepared.archive(to:destination)
        }
        await #expect(throws:CancellationError.self){try await task.value}
        #expect(try Data(contentsOf:destination)==original)
        await prepared.discard()
    }
}
