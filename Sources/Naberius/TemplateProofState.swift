import Foundation
import Observation
import NaberiusCore

@Observable final class TemplateProofState {
    private(set) var proof:TemplateProof?
    private(set) var pdf:URL?
    private(set) var engine:TectonicIdentity?
    private(set) var busy=false
    private(set) var message=""
    private(set) var template:DocumentTemplate?
    private var operation=UUID()
    private var task:Task<Void,Never>?
    let store:TemplateProofStore
    private let resolvePDF:(@MainActor (TemplateProofStore,TemplateProof)async->URL)?
    init(directory:URL,resolvePDF:(@MainActor (TemplateProofStore,TemplateProof)async->URL)?=nil) {
        store=TemplateProofStore(directory:directory);self.resolvePDF=resolvePDF
    }
    func load(_ template:DocumentTemplate,enginePath:String)async {
        cancel();let token=operation
        self.template=template;proof=nil;pdf=nil;engine=nil;message="";busy=true
        defer{if token==operation {busy=false}}
        guard let url=Composer.detectedEngine(custom:enginePath) else{message=NabError.missingEngine.localizedDescription;return}
        do {
            let identity=try await TectonicRuntime.inspect(url)
            let result=try await store.cached(template,engine:identity)
            let resolved:URL?
            if let result,result.status == .ready {resolved=await resolveURL(result)} else{resolved=nil}
            guard token==operation,!Task.isCancelled else{return}
            engine=identity;proof=result;pdf=resolved
        } catch is CancellationError {} catch {if token==operation {message=error.localizedDescription}}
    }
    @discardableResult func generate(prepare:Bool=false)->Task<Void,Never>? {
        guard !busy,let template,let engine else{return nil}
        cancel();let token=operation;busy=true;message="";pdf=nil;proof=nil
        task=Task {
            defer{if token==operation {busy=false}}
            do {
                let result=try await store.generate(template,engine:engine,prepare:prepare)
                let resolved=result.status == .ready ? await resolveURL(result) : nil
                guard token==operation,!Task.isCancelled else{return}
                proof=result;pdf=resolved
            } catch is CancellationError {} catch NabError.cancelled {} catch {if token==operation {message=error.localizedDescription}}
        }
        return task
    }
    private func resolveURL(_ result:TemplateProof)async->URL {
        if let resolvePDF {return await resolvePDF(store,result)}
        return await store.pdfURL(result)
    }
    func waitForTesting()async {await task?.value}
    func cancel() {operation=UUID();task?.cancel();task=nil;busy=false}
}
