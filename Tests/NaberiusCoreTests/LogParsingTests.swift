import Foundation
import Testing
@testable import NaberiusCore

struct LogParsingTests {
    private let root=URL(fileURLWithPath:"/tmp/diagnostic-project",isDirectory:true)
    @Test func `multiline package warnings preserve context without multiplying findings`() {
        let log="""
        Package hyperref Warning: Token not allowed in a PDF string:
        (hyperref)                removing `math shift' on input line 12.

        LaTeX Font Warning: Font shape `OT1/example' undefined
                            using another font on input line 15.

        Underfull \\hbox (badness 10000) in paragraph at lines 17--18
        """
        let items=CompositionDiagnostics.parse(log:log,sources:[:],workingDirectory:root)
        #expect(items.count==3 && items.allSatisfy{$0.severity == .warning})
        #expect(items[0].evidence.contains("removing"))
        #expect(items[1].evidence.contains("using another font"))
        #expect(items[2].title==L10n.text("Espaciado de composición por revisar"))
        #expect(items.allSatisfy{$0.target==nil})
    }
    @Test func `fatal errors take priority over words that resemble warnings`() {
        let log="""
        ! Undefined control sequence \\citationReference.
        l.24 \\citationReference
              {unknown}

        ! Runaway argument?
        {an unclosed value
        l.28 \\end{document}
        """
        let items=CompositionDiagnostics.parse(log:log,sources:[:],workingDirectory:root)
        #expect(items.count==2 && items.allSatisfy{$0.severity == .error})
        #expect(items[0].evidence.contains("l.24"))
        #expect(items.allSatisfy{$0.target==nil})
    }
    @Test func `quoted paths locate only allowlisted source files and preserve separate locations`() {
        let id=UUID(),source=root.appendingPathComponent("source folder/\(UUID().uuidString).tex")
        let log="""
        error: "\(source.path)":4: Undefined control sequence
        l.4 \\unknownCommand

        ./journal.cls:4: Undefined control sequence

        ./other.cls:4: Undefined control sequence
        """
        let items=CompositionDiagnostics.parse(log:log,sources:[id:source],workingDirectory:root)
        #expect(items.count==3)
        #expect(items[0].target == .block(id))
        #expect(items.dropFirst().allSatisfy{$0.target==nil})
    }
    @Test func `repeated passes and raw log echoes deduplicate but distinct files do not`() {
        let id=UUID(),file=root.appendingPathComponent("generated.tex")
        let text="warning: generated.tex:2: Overfull \\hbox (3pt too wide) in paragraph at lines 1--2"
        let log=text+"\n"+text+"\nOverfull \\hbox (3pt too wide) in paragraph at lines 1--2"
        let items=CompositionDiagnostics.parse(log:log,sources:[id:file],workingDirectory:root)
        #expect(items.count==1 && items[0].target == .block(id))
        let separate="warning: journal.cls:4: Package example Warning: Check layout\nwarning: other.cls:4: Package example Warning: Check layout"
        #expect(CompositionDiagnostics.parse(log:separate,sources:[:],workingDirectory:root).count==2)
    }
    @Test func `ordinary document text and notes do not become diagnostics`() {
        let log="This article discusses an undefined reference in programming.\nnote: input not found in auxiliary bibliography; rerunning\nText says error: hypothesis not found"
        #expect(CompositionDiagnostics.parse(log:log,sources:[:],workingDirectory:root).isEmpty)
    }
}

struct CompilationControlTests {
    private func fixture()throws->(URL,URL) {
        let work=FileManager.default.temporaryDirectory.appendingPathComponent("Naberius-process-test-"+UUID().uuidString,isDirectory:true)
        try FileManager.default.createDirectory(at:work,withIntermediateDirectories:true)
        let engine=work.appendingPathComponent("synthetic-engine")
        try "#!/bin/sh\nprintf '%s\\n' 'warning: package.sty not in cache'\nexec /bin/sleep 30\n".write(to:engine,atomically:true,encoding:.utf8)
        try FileManager.default.setAttributes([.posixPermissions:0o700],ofItemAtPath:engine.path)
        return (work,engine)
    }
    @Test func `deadline retains partial log and is not a resource preparation failure`()async throws {
        let (work,engine)=try fixture();defer{try? FileManager.default.removeItem(at:work)}
        try "warning: package.sty not in cache\n".write(to:work.appendingPathComponent("main.log"),atomically:true,encoding:.utf8)
        do {
            _=try await Composer.run(engine:engine,work:work,allowNetwork:false,timeLimit:0.2)
            Issue.record("Expected a timeout")
        } catch let failure as CompositionFailure {
            #expect(failure.reason == .timeout)
            #expect(failure.log.contains("package.sty not in cache"))
            #expect(!failure.canPrepareResources)
            #expect(failure.diagnostics.contains{$0.severity == .error && $0.id=="tex-timeout"})
        }
    }
    @Test func `explicit cancellation stays cancellation and waits for process termination`()async throws {
        let (work,engine)=try fixture();defer{try? FileManager.default.removeItem(at:work)}
        let task=Task {try await Composer.run(engine:engine,work:work,allowNetwork:false,timeLimit:10)}
        var started=false
        for _ in 0..<100 {
            if (try? String(contentsOf:work.appendingPathComponent("composition.log"),encoding:.utf8))?.contains("package.sty")==true {started=true;break}
            try await Task.sleep(for:.milliseconds(20))
        }
        task.cancel()
        await #expect(throws:CancellationError.self){try await task.value}
        #expect(started)
        // The fixture's log remains readable after the child has terminated.
        #expect(FileManager.default.fileExists(atPath:work.appendingPathComponent("composition.log").path))
    }
}
