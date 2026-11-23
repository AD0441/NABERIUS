import Foundation
import Testing
@testable import NaberiusCore

struct CompositionDiagnosticTests {
    @Test func `a missing editorial class names the resource and recovery actions`() {
        let summary=Composer.failureSummary(log:"! LaTeX Error: File `independent-journal.cls' not found.",allowNetwork:true)
        #expect(summary.contains("independent-journal.cls"));#expect(summary.contains("recursos"));#expect(summary.contains("libre"))
    }
    @Test func `offline missing fonts explain preparation without mislabeling syntax failures`() {
        let font="Font OT1/cmr/bx/n/9.8=cmbx9 at 9.8pt not loadable: Metric (TFM) file or installed font not found"
        let missing=Composer.failureSummary(log:font,allowNetwork:false)
        #expect(missing.contains("fuentes"));#expect(missing.contains("Configuración"))
        let pfb="warning: Could not locate a virtual/physical font for TFM \"cmmi7\"."
        #expect(Composer.failureSummary(log:pfb,allowNetwork:false).contains("cmmi7"))
        #expect(Composer.failureSummary(log:"Undefined control sequence",allowNetwork:false).contains("caché") == false)
        #expect(Composer.failureSummary(log:font,allowNetwork:true).contains("caché") == false)
    }

    @Test(arguments: [
        (#"Could not locate a virtual/physical font for TFM "zptmcm7v"."#, true),
        ("not loadable: Metric (TFM)", true),
        ("error: package.sty not in cache", true),
        ("Undefined control sequence", false),
        ("File `journal.cls' not found", false)
    ])
    func `only recoverable resource errors offer preparation`(_ log:String,_ expected:Bool) {
        let error=CompositionFailure(summary:"Failure",log:log,engine:URL(fileURLWithPath:"/test"))
        #expect(error.canPrepareResources==expected)
    }

    @Test func `engine discovery honors custom path and the current Codex runtime`() {
        let paths=Composer.enginePaths(custom:"/chosen/tectonic",
            environment:["CODEX_TECTONIC_PATH":"/app/runtime/tectonic","PATH":"/tools/bin:relative"],
            home:URL(fileURLWithPath:"/Users/test"))
        #expect(paths.first=="/chosen/tectonic")
        #expect(paths[1]=="/app/runtime/tectonic")
        #expect(paths.contains("/Users/test/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/tectonic/tectonic"))
        #expect(paths.contains("/tools/bin/tectonic"))
        #expect(paths.contains("relative/tectonic")==false)
    }
}
