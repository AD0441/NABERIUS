import SwiftUI
import NaberiusCore

struct QuickMathPreview:View {
    let latex:String
    let inline:Bool
    var guideWidth:Double?=nil
    var height:Double=105
    var report:(CGSize?)->Void = {_ in}
    @State private var result:QuickMathResult?
    private struct Request:Equatable {let latex:String;let inline:Bool}
    var body:some View {
        Group {
            switch result {
            case .image(let frame):
                ScrollView([.horizontal,.vertical]) {
                    if let image=NSImage(data:frame.data) {
                        let canvasWidth=max(frame.size.width,guideWidth ?? 0)+24
                        let canvasHeight=max(frame.size.height,60)+24
                        Image(nsImage:image).renderingMode(.template).resizable().foregroundStyle(.primary)
                            .frame(width:frame.size.width,height:frame.size.height).padding(12)
                            .frame(width:canvasWidth,height:canvasHeight,alignment:.topLeading)
                            .overlay(alignment:.topLeading) {
                                if let guideWidth {Rectangle().fill(.secondary.opacity(0.45)).frame(width:1,height:canvasHeight).offset(x:guideWidth+12).accessibilityHidden(true)}
                            }
                    }
                }
            case .unsupported:
                VStack(alignment:.leading,spacing:6) {
                    Label(L10n.text("Esta expresión necesita la prueba LaTeX"),systemImage:"info.circle").font(.callout)
                    Text(L10n.text("Puedes seguir editándola. Usa «Componer con LaTeX» para comprobarla con el motor.")).font(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth:.infinity,alignment:.leading).padding(12)
            case .cancelled,.none:ProgressView().controlSize(.small).frame(maxWidth:.infinity,maxHeight:.infinity)
            }
        }.frame(height:height).background(Color(nsColor:.textBackgroundColor),in:.rect(cornerRadius:8))
        .task(id:Request(latex:latex,inline:inline)) {
            result=nil;report(nil)
            do {try await Task.sleep(for:.milliseconds(80))} catch{return}
            let next=await QuickMathRenderer.shared.render(latex:latex,inline:inline)
            guard !Task.isCancelled else{return}
            result=next
            if case .image(let frame)=next {report(frame.size)}
        }
    }
}
