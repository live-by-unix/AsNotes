import Foundation
import PDFKit
import PencilKit
import UIKit

/// Handles PDF import, per-page rendering, and annotation composition.
@MainActor
final class PDFService {
    private let storage: FileStorage

    init(storage: FileStorage) {
        self.storage = storage
    }

    /// Imports a PDF into a notebook's attachment storage.
    /// Returns the stored file name.
    func importPDF(from url: URL, notebookID: UUID) throws -> String {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        guard PDFDocument(data: data) != nil else {
            throw PDFError.invalidPDF
        }
        let name = FileStorage.uniqueFileName(prefix: "pdf", ext: "pdf")
        _ = try storage.save(data, named: name, in: notebookID)
        return name
    }

    func document(fileName: String, notebookID: UUID) -> PDFDocument? {
        guard let data = try? storage.data(forFile: fileName, in: notebookID) else { return nil }
        return PDFDocument(data: data)
    }

    /// Renders a single PDF page to a UIImage at the given scale.
    func renderPage(_ page: PDFPage, scale: CGFloat = 2) -> UIImage {
        let bounds = page.bounds(for: .mediaBox)
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: bounds.size, format: format)
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: bounds.size))
            ctx.cgContext.saveGState()
            ctx.cgContext.translateBy(x: -bounds.origin.x, y: -bounds.origin.y)
            page.draw(with: .mediaBox, to: ctx.cgContext)
            ctx.cgContext.restoreGState()
        }
    }

    /// Exports an annotated PDF: draws each page's PKDrawing overlay onto the
    /// corresponding source page using PDFPage.addAnnotations-free drawing.
    func exportAnnotatedPDF(
        sourceFileName: String,
        notebookID: UUID,
        drawings: [Int: PKDrawing],
        to url: URL
    ) throws {
        guard let doc = document(fileName: sourceFileName, notebookID: notebookID) else {
            throw PDFError.documentUnavailable
        }
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [kCGPDFContextTitle as String: "Annotated PDF"]
        var mediaBox = CGRect(origin: .zero, size: CGSize(width: 612, height: 792))
        if let first = doc.page(at: 0) { mediaBox = first.bounds(for: .mediaBox) }
        let renderer = UIGraphicsPDFRenderer(bounds: mediaBox, format: format)
        try renderer.writePDF(to: url) { ctx in
            for i in 0..<doc.pageCount {
                ctx.beginPage()
                guard let page = doc.page(at: i) else { continue }
                let bounds = page.bounds(for: .mediaBox)
                ctx.cgContext.saveGState()
                ctx.cgContext.translateBy(x: -bounds.origin.x, y: -bounds.origin.y)
                page.draw(with: .mediaBox, to: ctx.cgContext)
                if let drawing = drawings[i], !drawing.strokes.isEmpty {
                    let img = drawing.image(from: bounds, scale: 2)
                    img.draw(in: bounds)
                }
                ctx.cgContext.restoreGState()
            }
        }
    }
}

enum PDFError: LocalizedError {
    case invalidPDF
    case documentUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidPDF: return "The selected file is not a valid PDF."
        case .documentUnavailable: return "The PDF document is unavailable."
        }
    }
}
