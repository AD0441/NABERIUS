import AppKit
import PDFKit
import SwiftUI
import Testing
@testable import Naberius
@testable import NaberiusCore

@MainActor struct WritingToolsAppTests {
    private func make()->Session {let s=Session(supportDirectory:FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString),preferences:UserDefaults(suiteName:UUID().uuidString));s.new();s.setAutomaticPreview(false);return s}
    @Test func `counts publish only the latest document and retain grapheme characters`()async throws {
        let session=make();defer{session.autosaveForTestingCleanup();try? FileManager.default.removeItem(at:session.support)}
        session.mutate{$0.blocks=[Block(String(repeating:"old ",count:5000))]}
        session.new();session.mutate{$0.blocks=[Block("Café dos")]}
        await session.waitForMetricsForTesting()
        #expect(session.writingMetrics.words==2);#expect(session.writingMetrics.characters==8)
        session.goHome();#expect(session.writingMetrics.words==0)
    }
    @Test func `checkpoint copy preserves semantic targets without overwriting the original file`()async throws {
        let session=make();defer{session.autosaveForTestingCleanup();try? FileManager.default.removeItem(at:session.support)}
        let original=try #require(session.document),store=CheckpointStore(directory:session.support.appendingPathComponent("History"))
        let entry=try await store.save(original,name:"Before"),copy=try await store.document(entry)
        session.mutate{$0.blocks[0].runs=[TextRun("Current work")]}
        session.openCheckpoint(copy)
        #expect(session.document?.id != original.id);#expect(session.document?.blocks==original.blocks);#expect(session.currentURL==nil)
        #expect(session.undo.canUndo==false);#expect(session.document?.assets==original.assets)
        try await session.finishRecovery()
        let url=session.support.appendingPathComponent("Recovery").appendingPathComponent(original.id.uuidString+".nab")
        let recovered=try await DocumentDisk().readRecovery(url)
        #expect(recovered.blocks[0].text=="Current work")
    }
    @Test func `notes use ordinary undo and structured object anchors survive edits`()throws {
        let session=make();defer{session.autosaveForTestingCleanup();try? FileManager.default.removeItem(at:session.support)}
        let node=AcademicNode(.equation);session.mutate{$0.insert(node)}
        let note=ReviewNote(anchor:.node,targetID:node.id,text:"Revisar ecuación")
        session.mutate{$0.reviewNotes=[note]}
        #expect(session.document?.schemaVersion==6)
        #expect(note.blockID(in:try #require(session.document)) != nil)
        session.undo.undo();#expect(session.document?.reviewNotes==nil)
        session.undo.redo();#expect(session.document?.reviewNotes==[note])
    }
    @Test func `PDF comments preserve the original and remain standard editable annotations`()async throws {
        let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString);try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true);defer{try? FileManager.default.removeItem(at:folder)}
        let pdf=PDFDocument(),image=NSImage(size:NSSize(width:400,height:600))
        image.lockFocus();NSColor.white.setFill();NSBezierPath(rect:NSRect(x:0,y:0,width:400,height:600)).fill();image.unlockFocus()
        let page=try #require(PDFPage(image:image));pdf.insert(page,at:0)
        let url=folder.appendingPathComponent("original.pdf");try #require(pdf.dataRepresentation()).write(to:url)
        let before=try Data(contentsOf:url),note=ReviewNote(anchor:.block,targetID:UUID(),text:"Comprobar resultado")
        let location=PDFSourceLocation(page:0,bounds:CGRect(x:30,y:50,width:100,height:20),blockID:note.targetID)
        let result=try await ReviewPDFExport.data(pdf:url,placements:[.init(note:note,location:location)])
        let copy=try #require(PDFDocument(data:result)),annotation=try #require(copy.page(at:0)?.annotations.first)
        #expect(annotation.type=="Text");#expect(annotation.contents==note.text)
        #expect(try Data(contentsOf:url)==before);#expect(PDFDocument(url:url)?.page(at:0)?.annotations.isEmpty==true)
        #expect(annotation.bounds.minX==30);#expect(abs(annotation.bounds.minY-(page.bounds(for:.mediaBox).maxY-70))<=3)
    }
    @Test func `typewriter does not move a selection or affect paginated writing`() {
        _=NSApplication.shared
        let session=make();defer{session.autosaveForTestingCleanup();try? FileManager.default.removeItem(at:session.support)}
        let text=NativeTextView(frame:NSRect(x:0,y:0,width:500,height:1800)),scroll=NSScrollView(frame:NSRect(x:0,y:0,width:500,height:300))
        scroll.documentView=text;text.session=session;text.string=String(repeating:"Una línea\n",count:80)
        session.focusMode=true;session.typewriterMode=true;session.pageMode=false
        text.setSelectedRange(NSRange(location:300,length:10));let bounds=scroll.contentView.bounds
        text.centerTypingCaret();#expect(scroll.contentView.bounds==bounds);#expect(text.selectedRange().length==10)
        text.setSelectedRange(NSRange(location:300,length:0));session.pageMode=true
        text.centerTypingCaret();#expect(scroll.contentView.bounds==bounds)
    }
}

@MainActor struct WritingToolsEvidenceTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_WRITING_CAPTURE_DIR"] != nil))
    func capture()async throws {
        _=NSApplication.shared
        let directory=URL(fileURLWithPath:try #require(ProcessInfo.processInfo.environment["NABERIUS_WRITING_CAPTURE_DIR"]))
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        let s=Session(supportDirectory:directory.appendingPathComponent("support"),preferences:UserDefaults(suiteName:UUID().uuidString));s.new(example:true);s.setAutomaticPreview(false)
        defer{s.autosaveForTestingCleanup()}
        s.selectedBlock=s.document?.blocks[0].id
        var ref=Reference();ref.title="Escritura académica y composición tipográfica";ref.authors="Pérez, Ana; Soto, Juan";ref.year="2026";ref.container="Revista de ejemplo"
        var cite=AcademicNode(.citation);cite.referenceIDs=[ref.id];cite.locator="24–27"
        s.mutate{$0.references=[ref];$0.insert(cite);$0.reviewNotes=[ReviewNote(anchor:.block,targetID:$0.blocks[0].id,text:"Revisar el título antes de preparar el envío editorial."),ReviewNote(anchor:.node,targetID:cite.id,text:"Comprobar el localizador de la referencia.")];$0.reviewNotes?[1].resolved=true}
        s.selectedNode=cite.id
        let store=CheckpointStore(directory:s.support.appendingPathComponent("History"));try await store.save(try #require(s.document),name:"Borrador antes de la revisión")
        await s.waitForMetricsForTesting();s.selectionText="La escritura se queda en tu Mac."
        for (suffix,appearance) in [("light",NSAppearance.Name.aqua),("dark",.darkAqua)] {
            try await render(ReviewNotesView(session:s),name:"notes-"+suffix,directory:directory,width:700,height:510,appearance:appearance)
            try await render(CheckpointView(session:s),name:"history-"+suffix,directory:directory,width:700,height:510,appearance:appearance)
            try await render(CitationCard(session:s),name:"citation-"+suffix,directory:directory,width:390,height:370,appearance:appearance)
            try await render(WritingCounts(session:s),name:"counts-"+suffix,directory:directory,width:340,height:400,appearance:appearance)
        }
        let prepared=try await EditorialExport.prepare(try #require(s.document)),markdown=try MarkdownExport(try #require(s.document))
        for (suffix,appearance) in [("light",NSAppearance.Name.aqua),("dark",.darkAqua)] {
            try await render(PortableExportView(session:s,editorial:true,prepared:prepared),name:"editorial-ready-"+suffix,directory:directory,width:700,height:510,appearance:appearance)
            try await render(PortableExportView(session:s,editorial:false,markdown:markdown),name:"markdown-ready-"+suffix,directory:directory,width:700,height:510,appearance:appearance)
        }
        await prepared.discard()
        try await render(PortableExportView(session:s,editorial:true),name:"editorial-empty",directory:directory,width:700,height:510)
        try await render(EditorWorkspace(session:s),name:"workspace",directory:directory,width:1160,height:770)
    }
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_WRITING_CAPTURE_DIR"] != nil))
    func damagedHistory()async throws {
        _=NSApplication.shared
        let directory=URL(fileURLWithPath:try #require(ProcessInfo.processInfo.environment["NABERIUS_WRITING_CAPTURE_DIR"]))
        let s=Session(supportDirectory:directory.appendingPathComponent("damaged-history-support"),preferences:UserDefaults(suiteName:UUID().uuidString));s.new(example:true);s.setAutomaticPreview(false)
        defer{s.autosaveForTestingCleanup()}
        let store=CheckpointStore(directory:s.support.appendingPathComponent("History")),d=try #require(s.document)
        let bad=try await store.save(d,name:"Corrupt fixture"),good=try await store.save(d,name:"Versión conservada")
        try Data("{}".utf8).write(to:s.support.appendingPathComponent("History").appendingPathComponent(d.id.uuidString).appendingPathComponent(bad.id.uuidString+".json"))
        #expect(try await store.inventory(for:d.id).entries.map(\.id)==[good.id])
        for (name,appearance) in [("light",NSAppearance.Name.aqua),("dark",.darkAqua)] {try await render(CheckpointView(session:s),name:"history-damaged-"+name,directory:directory,width:700,height:510,appearance:appearance)}
    }
    private func render<V:View>(_ view:V,name:String,directory:URL,width:Double,height:Double,appearance:NSAppearance.Name = .aqua)async throws {
        let host=NSHostingView(rootView:view.frame(width:width,height:height,alignment:.topLeading).background(Color(nsColor:.windowBackgroundColor)))
        host.appearance=NSAppearance(named:appearance)
        let window=NSWindow(contentRect:NSRect(x:0,y:0,width:width,height:height),styleMask:[.borderless],backing:.buffered,defer:false);window.contentView=host;host.frame=NSRect(x:0,y:0,width:width,height:height)
        window.layoutIfNeeded();host.layoutSubtreeIfNeeded();try await Task.sleep(for:.milliseconds(650));window.layoutIfNeeded();host.layoutSubtreeIfNeeded()
        let rep=try #require(host.bitmapImageRepForCachingDisplay(in:host.bounds));host.cacheDisplay(in:host.bounds,to:rep)
        try #require(rep.representation(using:.png,properties:[:])).write(to:directory.appendingPathComponent(name+".png"))
    }
}
