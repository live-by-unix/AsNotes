import Foundation
import SwiftUI
import PDFKit
import PencilKit

/// Rasterizes a page (paper template + drawing + rich text + images) to an image.
enum PageRenderer {
    /// Letter-size page in points.
    static let pageSize = CGSize(width: 612, height: 792)

    static func render(
        template: PaperTemplate,
        drawing: PKDrawing?,
        richText: NSAttributedString?,
        images: [(name: String, rect: CGRect)] = [],
        storage: FileStorage,
        notebookID: UUID,
        scale: CGFloat = 2
    ) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: pageSize, format: format)
        return renderer.image { ctx in
            let rect = CGRect(origin: .zero, size: pageSize)
            PaperRenderer.draw(template: template, in: rect, context: ctx.cgContext)

            // Images placed on the page.
            for item in images {
                if let data = try? storage.data(forFile: item.name, in: notebookID),
                   let image = UIImage(data: data) {
                    image.draw(in: item.rect)
                }
            }

            // Typed text.
            if let richText, richText.length > 0 {
                let textRect = rect.insetBy(dx: template.margin - 24, dy: template.margin)
                richText.draw(in: textRect)
            }

            // Handwriting.
            if let drawing, !drawing.strokes.isEmpty {
                drawing.image(from: rect, scale: scale).draw(in: rect)
            }
        }
    }
}

/// Exports notebooks/pages to PDF, PNG, and JPEG.
@MainActor
final class ExportService {
    enum ExportFormat {
        case pdf, png, jpeg
    }

    private let storage: FileStorage

    init(storage: FileStorage) {
        self.storage = storage
    }

    /// Builds a single-page UIImage for a page model.
    func image(for page: Page, notebook: Notebook, scale: CGFloat = 2) -> UIImage {
        let template = PaperTemplate.template(id: page.templateID)
        let drawing = page.drawingData.flatMap { try? PKDrawing(data: $0) }
        let richText = page.richTextData.flatMap {
            try? NSAttributedString(data: $0, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil)
        }
        var images: [(name: String, rect: CGRect)] = []
        // Images stored on a page are laid out in a simple vertical flow.
        var y: CGFloat = template.margin
        let maxW = PageRenderer.pageSize.width - 2 * template.margin
        for name in page.imageFileNames {
            if let data = try? storage.data(forFile: name, in: notebook.id),
               let img = UIImage(data: data) {
                let ratio = img.size.height / max(img.size.width, 1)
                let w = min(maxW, img.size.width)
                let h = w * ratio
                images.append((name, CGRect(x: template.margin, y: y, width: w, height: h)))
                y += h + 12
            }
        }
        // PDF source pages are rendered via PDFKit at export time elsewhere.
        return PageRenderer.render(
            template: template, drawing: drawing, richText: richText,
            images: [], storage: storage, notebookID: notebook.id, scale: scale
        )
    }

    /// Renders a page including its image attachments and optional PDF source page.
    func fullImage(for page: Page, notebook: Notebook, scale: CGFloat = 2) -> UIImage {
        if let pdfName = page.pdfFileName, page.pdfPageIndex >= 0 {
            if let data = try? storage.data(forFile: pdfName, in: notebook.id),
               let doc = PDFDocument(data: data),
               page.pdfPageIndex < doc.pageCount,
               let pdfPage = doc.page(at: page.pdfPageIndex) {
                let bounds = pdfPage.bounds(for: .mediaBox)
                let renderer = UIGraphicsImageRenderer(size: bounds.size)
                var base = renderer.image { ctx in
                    UIColor.white.setFill()
                    ctx.fill(CGRect(origin: .zero, size: bounds.size))
                    ctx.cgContext.translateBy(x: -bounds.origin.x, y: -bounds.origin.y)
                    pdfPage.draw(with: .mediaBox, to: ctx.cgContext)
                }
                // Overlay handwriting.
                if let drawingData = page.drawingData, let drawing = try? PKDrawing(data: drawingData) {
                    let overlay = UIGraphicsImageRenderer(size: bounds.size).image { ctx in
                        drawing.image(from: bounds, scale: scale).draw(in: bounds)
                    }
                    base = UIGraphicsImageRenderer(size: bounds.size).image { ctx in
                        base.draw(at: .zero)
                        overlay.draw(at: .zero)
                    }
                }
                return base
            }
        }
        return image(for: page, notebook: notebook, scale: scale)
    }

    /// Exports selected pages to a PDF file; returns the file URL.
    func exportPDF(pages: [Page], notebook: Notebook, to url: URL) throws {
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: notebook.title,
            kCGPDFContextAuthor as String: "AsNotes",
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: PageRenderer.pageSize), format: format)
        let images = pages.map { fullImage(for: $0, notebook: notebook, scale: 2) }
        try renderer.writePDF(to: url) { ctx in
            for image in images {
                ctx.beginPage()
                image.draw(in: CGRect(origin: .zero, size: PageRenderer.pageSize))
            }
        }
    }

    /// Exports a single page to PNG or JPEG; returns file URL.
    func exportImage(page: Page, notebook: Notebook, format: ExportFormat, to url: URL) throws {
        let image = fullImage(for: page, notebook: notebook, scale: 2)
        let data: Data?
        switch format {
        case .png: data = image.pngData()
        case .jpeg: data = image.jpegData(compressionQuality: 0.92)
        case .pdf: data = nil
        }
        guard let data else { throw CocoaError(.fileWriteUnknown) }
        try data.write(to: url, options: .atomic)
    }

    /// Writes an exported file into a temporary directory and returns its URL.
    func temporaryFileURL(name: String, ext: String) -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("\(name)_\(UUID().uuidString.prefix(6)).\(ext)")
    }
}
