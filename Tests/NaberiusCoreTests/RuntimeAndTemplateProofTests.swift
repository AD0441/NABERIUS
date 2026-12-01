import Foundation
import PDFKit
import Testing
@testable import NaberiusCore

struct RuntimeAndTemplateProofTests {
    @Test func `wrong binary formats are rejected before launching`()async throws {
        #expect(!TectonicRuntime.supportsAppleSilicon(Data("#!/bin/sh\n".utf8)))
        #expect(!TectonicRuntime.supportsAppleSilicon(Data(repeating:0,count:100)))
        var arm=Data([0xcf,0xfa,0xed,0xfe,0x0c,0,0,1]);arm.append(Data(repeating:0,count:24))
        #expect(TectonicRuntime.supportsAppleSilicon(arm))
        arm[4]=7;#expect(!TectonicRuntime.supportsAppleSilicon(arm))
        let file=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data("#!/bin/sh\nexit 0".utf8).write(to:file);try FileManager.default.setAttributes([.posixPermissions:0o755],ofItemAtPath:file.path)
        defer{try? FileManager.default.removeItem(at:file)}
        await #expect(throws:(any Error).self){try await TectonicRuntime.inspect(file)}
    }
    @Test func `keys invalidate package engine cache and probe revision`()async throws {
        let template=DocumentTemplate.builtins[0]
        var changed=template;changed.marginMM += 1
        let first=try TemplateProbe.templateSignature(template),other=try TemplateProbe.templateSignature(changed)
        #expect(first != other)
        let a=TemplateProbe.cacheKey(template:first,engine:"one",resources:"cache")
        #expect(a != TemplateProbe.cacheKey(template:other,engine:"one",resources:"cache"))
        #expect(a != TemplateProbe.cacheKey(template:first,engine:"two",resources:"cache"))
        #expect(a != TemplateProbe.cacheKey(template:first,engine:"one",resources:"changed"))
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:directory)}
        let before=try await TemplateProbe.resourceSignature(directory:directory)
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        try Data("font".utf8).write(to:directory.appendingPathComponent("font"))
        let after=try await TemplateProbe.resourceSignature(directory:directory)
        #expect(before != after)
    }
    @Test func `a probe keeps the editorial package and uses a separate document`()throws {
        let source=#"\documentclass{article}\begin{document}\section{Start}Example\end{document}"#
        var template=DocumentTemplate.builtins[0];template.package=try LaTeXTemplatePackage.analyze(files:[TemplateFile(path:"main.tex",data:Data(source.utf8))],sourceName:"Sample")
        let original=NabDocument(template:template),probe=TemplateProbe.document(template)
        #expect(probe.id != original.id && original.nodes.isEmpty)
        #expect(probe.template==original.template && probe.nodes.count==3)
        try NabArchive.validate(probe)
        #expect(TemplateProbe.referencePath(template)==nil)
        #expect(TemplateProbe.incompatible(template)==nil)
    }
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"]=="1"))
    func `a real proof is cached but a corrupt PDF or resource update invalidates it`()async throws {
        let engine=try await TectonicRuntime.inspect(try #require(Composer.detectedEngine()))
        #expect(engine.version=="0.17.0" && engine.sha256.count==64)
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:directory)}
        let store=TemplateProofStore(directory:directory),template=DocumentTemplate.builtins[0]
        let proof=try await store.generate(template,engine:engine)
        #expect(proof.status == .ready)
        #expect(try await store.cached(template,engine:engine)==proof)
        let url=await store.pdfURL(proof)
        let pdf=try #require(PDFDocument(url:url))
        #expect(pdf.string?.contains("Fin del documento") == true)
        #expect(pdf.string?.contains("Alfa")==true && pdf.string?.contains("Beta")==true)
        let resources=try await TemplateProbe.resourceSignature()
        let previous=TectonicRuntime.digest(Data(["naberius-template-proof-1",try TemplateProbe.templateSignature(template),engine.sha256,resources].joined(separator:"|").utf8))
        #expect(proof.key != previous)
        try Data("invalid".utf8).write(to:url)
        #expect(try await store.cached(template,engine:engine)==nil)
    }
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_CLEAN_ENGINE"]=="1"))
    func `an empty cache prepares explicitly and composes later with the network denied`()async throws {
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent("Naberius-Clean-"+UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:directory)}
        let engine=try #require(ProcessInfo.processInfo.environment["NABERIUS_OFFICIAL_ENGINE"]).withURL
        let identity=try await TectonicRuntime.inspect(engine)
        #expect(identity.version=="0.17.0")
        let store=TemplateProofStore(directory:directory.appendingPathComponent("proofs"))
        let cache=directory.appendingPathComponent("cache"),template=DocumentTemplate.builtins[0]
        let before=try await store.generate(template,engine:identity,resources:cache)
        #expect(before.status == .needsResources)
        let ready=try await store.generate(template,engine:identity,prepare:true,resources:cache)
        #expect(ready.status == .ready)
        let offline=try await store.generate(template,engine:identity,resources:cache)
        #expect(offline.status == .ready)
        if let output=ProcessInfo.processInfo.environment["NABERIUS_RUNTIME_CAPTURE_DIR"] {
            let target=URL(fileURLWithPath:output);try FileManager.default.createDirectory(at:target,withIntermediateDirectories:true)
            try JSONEncoder().encode([before,ready,offline]).write(to:target.appendingPathComponent("clean-cache.json"))
            try Data(contentsOf:await store.pdfURL(offline)).write(to:target.appendingPathComponent("clean-cache.pdf"))
        }
    }
}
private extension String {var withURL:URL {URL(fileURLWithPath:self)}}

struct TemplateProofWarningTests {
    @Test(.enabled(if:ProcessInfo.processInfo.environment["NABERIUS_COMPOSE"]=="1"))
    func `a successful PDF with missing glyphs explicitly reports its warnings`()async throws {
        var template=DocumentTemplate.builtins[0]
        let source=#"\documentclass{article}\AtBeginDocument{α}\begin{document}\section{Start}Body\end{document}"#
        template.package=try LaTeXTemplatePackage.analyze(files:[TemplateFile(path:"main.tex",data:Data(source.utf8))],sourceName:"Missing glyph fixture")
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:directory)}
        let engine=try await TectonicRuntime.inspect(try #require(Composer.detectedEngine()))
        let proof=try await TemplateProofStore(directory:directory).generate(template,engine:engine)
        #expect(proof.status == .ready)
        #expect(proof.log.contains("Missing character"))
        #expect(proof.detail.contains("aviso"))
    }
}
