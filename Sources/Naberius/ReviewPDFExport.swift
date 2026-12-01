import Foundation
import PDFKit
import NaberiusCore

struct ReviewPDFExport {
    struct Placement:Sendable {let note:ReviewNote;let location:PDFSourceLocation}
    @concurrent static func data(pdf:URL,placements:[Placement])async throws->Data {
        try Task.checkCancellation()
        guard let document=PDFDocument(url:pdf),!placements.isEmpty else{throw NabError.invalid(L10n.text("No hay notas con ubicación comprobada para este PDF."))}
        for item in placements {
            try Task.checkCancellation()
            guard let page=document.page(at:item.location.page),page.rotation==0 else{throw NabError.invalid(L10n.text("Una nota no tiene una página PDF compatible."))}
            let bounds=page.bounds(for:.mediaBox),source=item.location.bounds
            guard source.minX.isFinite,source.minY.isFinite,source.width.isFinite,source.height.isFinite,source.width>=0,source.height>=0 else{throw NabError.invalid(L10n.text("La ubicación de una nota no es válida."))}
            let x=min(bounds.maxX-22,max(bounds.minX,bounds.minX+source.minX))
            let y=min(bounds.maxY-22,max(bounds.minY,bounds.maxY-source.maxY))
            let annotation=PDFAnnotation(bounds:CGRect(x:x,y:y,width:22,height:22),forType:.text,withProperties:nil)
            annotation.contents=item.note.text
            annotation.userName="Naberius"
            annotation.modificationDate=Date()
            annotation.iconType = .comment
            page.addAnnotation(annotation)
        }
        guard let data=document.dataRepresentation() else{throw NabError.invalid(L10n.text("No se pudo crear la copia PDF con notas."))}
        return data
    }
}
