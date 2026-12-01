import AppKit
import SwiftMath

nonisolated struct QuickMathImage:Sendable {
    let data:Data
    let size:CGSize
}
nonisolated enum QuickMathResult:Sendable {
    case image(QuickMathImage),unsupported(String),cancelled
}
/// Serial background rendering. Only encoded image data crosses into the UI.
actor QuickMathRenderer {
    static let shared=QuickMathRenderer()
    nonisolated struct Key:Hashable,Sendable {let latex:String;let inline:Bool}
    private var cache:[Key:QuickMathImage]=[:]
    private var order:[Key]=[]
    private var bytes=0
    func render(latex:String,inline:Bool=false)->QuickMathResult {
        guard !Task.isCancelled else{return .cancelled}
        guard latex.utf8.count<=16_384 else{return .unsupported("size")}
        let key=Key(latex:latex,inline:inline)
        if let cached=cache[key] {touch(key);return .image(cached)}
        var math=MathImage(latex:latex,fontSize:44,textColor:.black,labelMode:inline ? .text : .display)
        let (error,image,_)=math.asImage()
        guard !Task.isCancelled else{return .cancelled}
        guard error==nil,let image else{return .unsupported(error?.localizedDescription ?? "render")}
        let size=image.size
        guard size.width>0,size.height>0,size.width<=12_000,size.height<=12_000,size.width*size.height<=4_000_000 else{return .unsupported("size")}
        guard let tiff=image.tiffRepresentation,let bitmap=NSBitmapImageRep(data:tiff),let png=bitmap.representation(using:.png,properties:[:]) else{return .unsupported("image")}
        guard !Task.isCancelled else{return .cancelled}
        let frame=QuickMathImage(data:png,size:CGSize(width:size.width/2,height:size.height/2))
        while !order.isEmpty && (order.count>=32 || bytes+png.count>8*1024*1024) {
            let oldest=order.removeFirst();bytes -= cache.removeValue(forKey:oldest)?.data.count ?? 0
        }
        if png.count<=8*1024*1024 {cache[key]=frame;bytes += png.count;touch(key)}
        return .image(frame)
    }
    private func touch(_ key:Key) {order.removeAll{$0==key};order.append(key)}
    func clear() {cache.removeAll();order=[];bytes=0}
    func statistics()->(entries:Int,bytes:Int) {(order.count,bytes)}
}
