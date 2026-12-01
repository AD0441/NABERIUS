import Foundation

public struct WritingMetrics:Equatable,Sendable {
    public let words:Int
    public let characters:Int
    public let charactersWithoutSpaces:Int
    public init(_ text:String) {
        let clean=text.replacingOccurrences(of:"\u{fffc}",with:"")
        characters=clean.count
        charactersWithoutSpaces=clean.filter{!$0.isWhitespace}.count
        var count=0
        let wordsText=text.replacingOccurrences(of:"\u{fffc}",with:" ")
        wordsText.enumerateSubstrings(in:wordsText.startIndex..<wordsText.endIndex,options:.byWords){_,_,_,_ in count += 1}
        words=count
    }
}

public struct ReviewNote:Codable,Equatable,Identifiable,Sendable {
    public enum Anchor:String,Codable,Sendable {case block,node}
    public var id=UUID()
    public var anchor:Anchor
    public var targetID:UUID
    public var text:String
    public var resolved=false
    public var created=Date(timeIntervalSince1970:floor(Date().timeIntervalSince1970))
    public init(anchor:Anchor,targetID:UUID,text:String) {self.anchor=anchor;self.targetID=targetID;self.text=text}
    public func blockID(in document:NabDocument)->UUID? {
        switch anchor {
        case .block:document.blocks.first{$0.id==targetID}?.id
        case .node:document.blocks.first{$0.runs.contains{$0.nodeID==targetID}}?.id
        }
    }
}

/// Named snapshots are explicit actions; the portable document never recursively embeds its history.
public actor CheckpointStore {
    public struct Entry:Codable,Equatable,Identifiable,Sendable {
        public let id:UUID
        public let documentID:UUID
        public let name:String
        public let date:Date
        public let bytes:Int
        public let words:Int
    }
    private struct Snapshot:Codable {let entry:Entry;let data:Data;let fingerprint:Data}
    private let directory:URL
    private let limit:Int
    private let byteLimit:Int
    public init(directory:URL,limit:Int=12,byteLimit:Int=128*1024*1024) {
        self.directory=directory;self.limit=max(1,min(100,limit));self.byteLimit=max(1024,byteLimit)
    }
    private func folder(_ id:UUID)->URL {directory.appendingPathComponent(id.uuidString,isDirectory:true)}
    private func file(_ entry:Entry)->URL {folder(entry.documentID).appendingPathComponent(entry.id.uuidString+".json")}
    private func read(_ url:URL)throws->Snapshot {
        let size=try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
        guard size<=byteLimit else{throw NabError.invalid(L10n.text("La versión supera el límite del historial."))}
        let value=try JSONDecoder().decode(Snapshot.self,from:Data(contentsOf:url))
        guard value.entry.bytes==value.data.count,value.fingerprint==NabArchive.fingerprint(value.data),url.lastPathComponent==value.entry.id.uuidString+".json" else{throw NabError.invalid(L10n.text("La versión guardada está dañada."))}
        return value
    }
    public struct Inventory:Sendable {public let entries:[Entry];public let damaged:[UUID]}
    public func inventory(for id:UUID)throws->Inventory {
        guard FileManager.default.fileExists(atPath:folder(id).path) else{return Inventory(entries:[],damaged:[])}
        let urls=try FileManager.default.contentsOfDirectory(at:folder(id),includingPropertiesForKeys:nil)
        var entries:[Entry]=[],damaged:[UUID]=[]
        for url in urls where url.pathExtension=="json" {
            guard let fileID=UUID(uuidString:url.deletingPathExtension().lastPathComponent) else{continue}
            do {let entry=try read(url).entry
                guard entry.documentID==id else{throw NabError.invalid(L10n.text("La versión pertenece a otro documento."))}
                entries.append(entry)
            } catch {damaged.append(fileID)}
        }
        return Inventory(entries:entries.sorted{$0.date>$1.date},damaged:damaged.sorted{$0.uuidString<$1.uuidString})
    }
    public func entries(for id:UUID)throws->[Entry] {try inventory(for:id).entries}
    public func removeDamaged(documentID:UUID,id:UUID)throws {
        let state=try inventory(for:documentID)
        guard state.damaged.contains(id) else{throw NabError.invalid(L10n.text("La versión ya no está dañada. Revisa el historial de nuevo."))}
        try FileManager.default.removeItem(at:folder(documentID).appendingPathComponent(id.uuidString+".json"))
    }
    @discardableResult public func save(_ document:NabDocument,name:String)throws->Entry {
        let name=name.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !name.isEmpty,name.count<=100 else{throw NabError.invalid(L10n.text("Escribe un nombre de hasta 100 caracteres."))}
        let data=try NabArchive.encode(document)
        let entry=Entry(id:UUID(),documentID:document.id,name:name,date:Date(),bytes:data.count,words:document.wordCount)
        let snapshot=try JSONEncoder().encode(Snapshot(entry:entry,data:data,fingerprint:NabArchive.fingerprint(data)))
        guard snapshot.count<=byteLimit else{throw NabError.invalid(L10n.text("La versión supera el límite del historial."))}
        let inventory=try inventory(for:document.id),old=inventory.entries
        let damagedBytes=try inventory.damaged.reduce(0){sum,id in
            let size=try folder(document.id).appendingPathComponent(id.uuidString+".json").resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
            guard size<=byteLimit,sum<=byteLimit-size else{throw NabError.invalid(L10n.text("Elimina las versiones dañadas del historial para liberar espacio."))}
            return sum+size
        }
        guard inventory.damaged.count<limit,snapshot.count<=byteLimit-damagedBytes else{throw NabError.invalid(L10n.text("Elimina las versiones dañadas del historial para liberar espacio."))}
        try FileManager.default.createDirectory(at:folder(document.id),withIntermediateDirectories:true)
        try snapshot.write(to:file(entry),options:.atomic)
        var total=snapshot.count+damagedBytes
        for (index,item) in old.enumerated() {
            let url=file(item),size=try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
            if index+1+inventory.damaged.count>=limit || total+size>byteLimit {try FileManager.default.removeItem(at:url)} else {total += size}
        }
        return entry
    }
    public func document(_ entry:Entry,asCopy:Bool=true)throws->NabDocument {
        let snapshot=try read(file(entry))
        guard snapshot.entry==entry else{throw NabError.invalid(L10n.text("La versión guardada cambió."))}
        var d=try NabArchive.decode(snapshot.data)
        guard d.id==entry.documentID else{throw NabError.invalid(L10n.text("La versión pertenece a otro documento."))}
        if asCopy {d.id=UUID();d.modified=Date()}
        return d
    }
    public func remove(_ entry:Entry)throws {try FileManager.default.removeItem(at:file(entry))}
}
