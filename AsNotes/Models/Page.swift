import Foundation
import SwiftData

/// A single page inside a paginated notebook, or the backing page of a canvas.
/// For infinite notebooks a single Page holds the whole drawing surface.
@Model
final class Page {
    var id: UUID = UUID()
    var index: Int = 0
    var templateID: String = PaperTemplate.blank.id

    /// Archived PKDrawing data.
    var drawingData: Data? = nil

    /// Archived NSAttributedString for typed text content.
    var richTextData: Data? = nil

    /// JSON-encoded array of image file names stored in the attachments directory.
    var imageFileNames: [String] = []

    /// Source PDF file name in attachments, nil for regular pages.
    var pdfFileName: String? = nil
    var pdfPageIndex: Int = 0

    /// Cached OCR text produced by the Vision framework.
    var ocrText: String = ""

    /// Infinite-canvas payload: JSON with tile drawings (base64 PKDrawing)
    /// and viewport state. Only used by infinite notebooks.
    var canvasData: Data? = nil

    var createdAt: Date = Date()
    var modifiedAt: Date = Date()

    @Relationship(inverse: \Notebook.pages)
    var notebook: Notebook? = nil

    init(index: Int, notebook: Notebook? = nil, templateID: String = PaperTemplate.blank.id) {
        self.index = index
        self.notebook = notebook
        self.templateID = templateID
    }

    var imageFileNamesList: [String] { imageFileNames }
}
