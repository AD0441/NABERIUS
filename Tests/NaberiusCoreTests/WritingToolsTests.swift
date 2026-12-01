import Foundation
import Testing
@testable import NaberiusCore

struct WritingToolsTests {
    private func root()->URL {FileManager.default.temporaryDirectory.appendingPathComponent("writing-"+UUID().uuidString)}
    @Test func `notes preserve identity in archives and recover edits and deletion`()async throws {
        let folder=root();defer{try? FileManager.default.removeItem(at:folder)}
        var d=NabDocument.example;let disk=DocumentDisk()
        try await disk.recovery(d,directory:folder)
        let note=ReviewNote(anchor:.block,targetID:d.blocks[0].id,text:"Revisar título")
        d.reviewNotes=[note];d.schemaVersion=6;d.modified=Date().addingTimeInterval(1)
        try await disk.journal(d,directory:folder)
        let url=folder.appendingPathComponent(d.id.uuidString+".nab")
        let recovered=try await disk.readRecovery(url)
        #expect(recovered.reviewNotes==[note]);#expect(recovered.schemaVersion==6)
        #expect(try NabArchive.decode(NabArchive.encode(d)).reviewNotes==[note])
        d.reviewNotes=[];d.modified=Date().addingTimeInterval(2);try await disk.journal(d,directory:folder)
        #expect(try await disk.readRecovery(url).reviewNotes==[])
        d.blocks.removeFirst();#expect(note.blockID(in:d)==nil)
    }
    @Test func `old JSON without notes still decodes and duplicate note identities are rejected`()throws {
        let d=NabDocument.example,encoder=JSONEncoder()
        var json=try #require(JSONSerialization.jsonObject(with:encoder.encode(d)) as? [String:Any]);json.removeValue(forKey:"reviewNotes")
        #expect(try JSONDecoder().decode(NabDocument.self,from:JSONSerialization.data(withJSONObject:json)).reviewNotes==nil)
        var invalid=d;let note=ReviewNote(anchor:.block,targetID:d.blocks[0].id,text:"Revisar")
        invalid.reviewNotes=[note,note]
        #expect(throws:(any Error).self){try NabArchive.encode(invalid)}
    }
    @Test func `named history retains resources follows moved documents and restores as independent copy`()async throws {
        let folder=root();defer{try? FileManager.default.removeItem(at:folder)}
        let store=CheckpointStore(directory:folder,limit:2)
        var d=NabDocument.example
        var reference=Reference();reference.title="Study";d.references=[reference]
        d.assets=[Asset(name:"image.png",mediaType:"image/png",data:Data([1,2,3]))]
        let first=try await store.save(d,name:"Primera")
        d.blocks[0].runs=[TextRun("Segunda")];let second=try await store.save(d,name:"Segunda")
        d.blocks[0].runs=[TextRun("Tercera")];let third=try await store.save(d,name:"Tercera")
        #expect(try await store.entries(for:d.id).map(\.id)==[third.id,second.id])
        #expect(throws:(any Error).self){try Data(contentsOf:folder.appendingPathComponent(d.id.uuidString).appendingPathComponent(first.id.uuidString+".json"))}
        let copy=try await store.document(second),original=try await store.document(second,asCopy:false)
        #expect(copy.id != d.id);#expect(copy.blocks==original.blocks);#expect(copy.assets==d.assets);#expect(copy.references==d.references)
        let moved=try NabArchive.decode(NabArchive.encode(d));#expect(try await store.entries(for:moved.id).count==2)
        try await store.remove(second);#expect(try await store.entries(for:d.id).count==1)
    }
    @Test func `history refuses a corrupted snapshot and oversized storage`()async throws {
        let folder=root();defer{try? FileManager.default.removeItem(at:folder)}
        let store=CheckpointStore(directory:folder);let d=NabDocument.example,entry=try await store.save(d,name:"Version")
        let url=folder.appendingPathComponent(d.id.uuidString).appendingPathComponent(entry.id.uuidString+".json")
        try Data("{}".utf8).write(to:url)
        await #expect(throws:(any Error).self){try await store.document(entry)}
        let tiny=CheckpointStore(directory:folder.appendingPathComponent("tiny"),byteLimit:1024)
        var huge=d;huge.blocks=[Block(UUID().uuidString+String(repeating:"abcdef",count:2000))];huge.assets=[Asset(name:"random",mediaType:"image/png",data:Data((0..<4096).map{_ in UInt8.random(in:0...255)}))]
        await #expect(throws:(any Error).self){try await tiny.save(huge,name:"Too large")}
    }
    @Test func `one damaged checkpoint does not hide healthy history or prevent another save`()async throws {
        let folder=root();defer{try? FileManager.default.removeItem(at:folder)}
        let store=CheckpointStore(directory:folder),d=NabDocument.example
        let bad=try await store.save(d,name:"Damaged"),good=try await store.save(d,name:"Healthy")
        try Data("{}".utf8).write(to:folder.appendingPathComponent(d.id.uuidString).appendingPathComponent(bad.id.uuidString+".json"))
        let state=try await store.inventory(for:d.id)
        #expect(state.entries.map(\.id)==[good.id]);#expect(state.damaged==[bad.id])
        let latest=try await store.save(d,name:"After damage")
        #expect(try await store.entries(for:d.id).map(\.id)==[latest.id,good.id])
        try await store.removeDamaged(documentID:d.id,id:bad.id)
        #expect(try await store.inventory(for:d.id).damaged.isEmpty)
        #expect(try await store.document(good,asCopy:false).blocks==d.blocks)
    }
    @Test func `Markdown preserves math tables links and resources after relocation with explicit losses`()throws {
        let folder=root(),moved=root();defer{try? FileManager.default.removeItem(at:folder);try? FileManager.default.removeItem(at:moved)}
        var d=NabDocument();d.blocks=[Block("Título",style:.title),Block("Sección",style:.heading1),Block()]
        var run=TextRun("énfasis [literal]",bold:true,italic:true);run.link="https://example.org/path(one)?q=a%20b";d.blocks[2].runs=[run]
        var equation=AcademicNode(.equation);equation.math.operation = .fraction;equation.math.first="α";d.insert(equation)
        var table=AcademicNode(.table);table.rows=[["A|B","Valor"],["uno\ndos","2"]];d.insert(table)
        let asset=Asset(name:"../../unsafe.png",mediaType:"image/png",data:Data([1,2,3]));d.assets=[asset]
        var figure=AcademicNode(.figure);figure.assetID=asset.id;figure.alt="Figura";d.insert(figure)
        var citation=AcademicNode(.citation);var ref=Reference();ref.authors="Pérez, Ana";ref.year="2024";ref.title="Estudio";d.references=[ref];citation.referenceIDs=[ref.id];d.insert(citation)
        let original=d,export=try MarkdownExport(d)
        #expect(export.text.contains("\\frac{\\alpha "))
        #expect(export.text.contains("A\\|B"));#expect(export.text.contains("uno<br>dos"));#expect(export.text.contains("%28one%29"));#expect(export.text.contains("q=a%20b"))
        #expect(export.resources.first?.path=="assets/"+asset.id.uuidString+".png")
        #expect(export.warnings.count>=3);#expect(d==original)
        try export.write(to:folder,references:d.references);try FileManager.default.moveItem(at:folder,to:moved)
        #expect(try Data(contentsOf:moved.appendingPathComponent(export.resources[0].path))==asset.data)
        #expect(FileManager.default.fileExists(atPath:moved.appendingPathComponent("EXPORT-REPORT.txt").path))
    }
    @Test func `literal paragraph punctuation never turns into Markdown structure`()throws {
        var d=NabDocument();d.blocks=[Block("- aviso"),Block("+ dato"),Block("1. paso"),Block("1) dato"),Block("---"),Block("Título\n===")]
        d.metadata.authors="Nombre del autor"
        let result=try MarkdownExport(d)
        #expect(result.text.contains("\\- aviso"));#expect(result.text.contains("\\+ dato"));#expect(result.text.contains("1\\. paso"));#expect(result.text.contains("1\\) dato"));#expect(result.text.contains("\\-\\-\\-"));#expect(result.text.contains("\\=\\=\\="))
        #expect(result.metadata.authors==d.metadata.authors)
    }
    @Test func `word and character counts handle composed Unicode and object placeholders`() {
        let value=WritingMetrics("Hola, café 👨‍👩‍👧‍👦\n\u{fffc}")
        #expect(WritingMetrics("one\u{fffc}two").words==2);#expect(value.words==2);#expect(value.characters==13);#expect(value.charactersWithoutSpaces==10)
    }
    @Test func `editorial ZIP inventory matches resources and refuses changed staged bytes`()async throws {
        let folder=root();try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true);defer{try? FileManager.default.removeItem(at:folder)}
        let prepared=try await EditorialExport.prepare(NabDocument.example)
        #expect(prepared.main=="main.tex");#expect(prepared.files.contains{$0.path=="fonts/lmroman10-regular.otf"});#expect(prepared.licenses.isEmpty==false)
        let zip=folder.appendingPathComponent("project.zip");try await prepared.archive(to:zip)
        let process=Process();process.executableURL=URL(fileURLWithPath:"/usr/bin/ditto");process.arguments=["-x","-k",zip.path,folder.appendingPathComponent("moved").path];try process.run();process.waitUntilExit();#expect(process.terminationStatus==0)
        #expect(try Data(contentsOf:folder.appendingPathComponent("moved/main.tex"))==Data(contentsOf:prepared.directory.appendingPathComponent("main.tex")))
        try "changed".write(to:prepared.directory.appendingPathComponent("main.tex"),atomically:true,encoding:.utf8)
        await #expect(throws:(any Error).self){try await prepared.archive(to:zip)}
        await prepared.discard()
    }
}
