import AppKit
import Foundation
import Testing
@testable import Naberius
@testable import NaberiusCore

@MainActor
struct QuickMathTests {
    @Test func `native preview covers all structured recipes and every offered symbol`()async throws {
        let renderer=QuickMathRenderer()
        for tool in MathTools.all {
            var expression=MathExpression()
            expression.root=try tool.applying(to:MathTerm("x"),at:[]).root
            let result=await renderer.render(latex:LaTeX.equation(expression))
            guard case .image(let image)=result else{Issue.record("Unsupported catalog item: \(tool.name)");continue}
            #expect(image.size.width>0 && image.size.height>0 && !image.data.isEmpty)
            #expect(NSImage(data:image.data) != nil)
        }
        let result=await renderer.render(latex:#"\begin{aligned}x &=1 \\ y &=2\end{aligned}"#)
        guard case .image=result else{Issue.record("Expected aligned preview");return}
    }
    @Test func `unsupported or oversized input returns a fallback without invoking TeX`()async {
        let renderer=QuickMathRenderer()
        for latex in [#"\unknownCommand{x}"#,String(repeating:"x",count:17000)] {
            guard case .unsupported=await renderer.render(latex:latex) else{Issue.record("Expected fallback");continue}
        }
    }
    @Test func `cache is bounded and cancellation produces no image`()async {
        let renderer=QuickMathRenderer()
        for index in 0..<40 {_=await renderer.render(latex:"x+\(index)")}
        let statistics=await renderer.statistics()
        #expect(statistics.entries==32 && statistics.bytes<=8*1024*1024)
        let task=Task {await renderer.render(latex:"cancelled")}
        task.cancel()
        guard case .cancelled=await task.value else{Issue.record("Expected canceled result");return}
    }
    @Test func `favorites and recent tools survive relaunch without changing documents`()throws {
        let suite=UUID().uuidString,prefs=try #require(UserDefaults(suiteName:suite))
        defer{prefs.removePersistentDomain(forName:suite)}
        let state=MathPaletteState(preferences:prefs)
        state.toggleFavorite("fraction-root");state.toggleFavorite("symbol-α")
        state.recordUse("fraction-root");state.recordUse("symbol-α");state.recordUse("fraction-root")
        let reopened=MathPaletteState(preferences:prefs)
        #expect(reopened.favorites==["fraction-root","symbol-α"])
        #expect(reopened.recent==["fraction-root","symbol-α"])
        reopened.toggleFavorite("fraction-root");reopened.recordUse("invalid")
        #expect(reopened.favorites==["symbol-α"] && reopened.recent.count==2)
    }
    @Test func `palette insertion preserves equation identity cursor and undo history`()throws {
        _=NSApplication.shared
        let session=Session(supportDirectory:FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),preferences:UserDefaults(suiteName:UUID().uuidString))
        defer{session.autosaveForTestingCleanup();try? FileManager.default.removeItem(at:session.support)}
        session.new();session.automaticPreview=false;session.undo.groupsByEvent=false
        let equation=AcademicNode(.equation)
        session.mutate(registerUndo:false){$0.insert(equation)}
        let before=try #require(session.document)
        session.undo.beginUndoGrouping()
        let selected=session.insertMathTool("fraction-root",equationID:equation.id,path:[])
        session.undo.endUndoGrouping()
        #expect(selected==[0,0])
        #expect(session.document?.nodes.first?.id==equation.id)
        #expect(session.document?.cursor==before.cursor && session.document?.blocks==before.blocks)
        #expect(session.document?.schemaVersion==max(before.schemaVersion,5))
        let updated=session.document?.nodes
        session.undo.undo();#expect(session.document?.nodes==before.nodes)
        session.undo.redo();#expect(session.document?.nodes==updated)
        #expect(session.mathPalette.recent.first=="fraction-root")
        #expect(session.insertMathTool("invalid",equationID:equation.id,path:[])==nil)
    }
}
