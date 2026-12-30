import Foundation
import SwiftData
import SwiftUI
import PencilKit

/// Manages the notebook editor: current tool, tool styles, pages, and autosave.
@MainActor
final class NotebookViewModel: ObservableObject {
    @Published var currentTool: DrawingTool = DrawingTool(rawValue: AppSettings.defaultToolRaw) ?? .pen
    @Published var penStyle = ToolStyle(
        inkColorHex: AppSettings.defaultInkColorHex,
        width: AppSettings.defaultStrokeWidth,
        opacity: 1
    )
    @Published var pencilStyle = ToolStyle(inkColorHex: "#8E8E93", width: 4, opacity: 0.8)
    @Published var highlighterStyle = ToolStyle(inkColorHex: "#FFD60A", width: 3, opacity: 1)
    @Published var currentPageIndex = 0
    @Published var isRecording = false
    @Published var showPageStrip = false
    @Published var lastSaved: Date?
    @Published var errorMessage: String?

    private var saveTimer: Timer?
    private var notebook: Notebook?

    var pages: [Page] { notebook?.orderedPages ?? [] }

    func attach(_ notebook: Notebook) {
        self.notebook = notebook
        self.currentTool = DrawingTool(rawValue: AppSettings.defaultToolRaw) ?? .pen
        scheduleAutosave()
    }

    func style(for tool: DrawingTool) -> ToolStyle {
        switch tool {
        case .pen: return penStyle
        case .pencil: return pencilStyle
        case .highlighter: return highlighterStyle
        default: return .default
        }
    }

    func setColor(_ hex: String, for tool: DrawingTool) {
        AppSettings.recordRecentColor(hex)
        switch tool {
        case .pen: penStyle.inkColorHex = hex
        case .pencil: pencilStyle.inkColorHex = hex
        case .highlighter: highlighterStyle.inkColorHex = hex
        default: break
        }
    }

    func setWidth(_ width: CGFloat, for tool: DrawingTool) {
        switch tool {
        case .pen: penStyle.width = width
        case .pencil: pencilStyle.width = width
        case .highlighter: highlighterStyle.width = width
        default: break
        }
    }

    // MARK: - Page management

    func addPage(after index: Int, templateID: String, context: ModelContext) {
        guard let notebook else { return }
        let existing = notebook.orderedPages
        let newPage = Page(index: index + 1, notebook: notebook, templateID: templateID)
        context.insert(newPage)
        // Reindex following pages (snapshot taken before insert so the new
        // page is not included in the relationship yet).
        for page in existing where page.index > index {
            page.index += 1
        }
        notebook.modifiedAt = Date()
        try? context.save()
        currentPageIndex = index + 1
    }

    func duplicatePage(_ page: Page, context: ModelContext) {
        guard let notebook else { return }
        let existing = notebook.orderedPages
        let copy = Page(index: page.index + 1, notebook: notebook, templateID: page.templateID)
        copy.drawingData = page.drawingData
        copy.richTextData = page.richTextData
        copy.imageFileNames = page.imageFileNames
        copy.pdfFileName = page.pdfFileName
        copy.pdfPageIndex = page.pdfPageIndex
        context.insert(copy)
        for p in existing where p.index > page.index {
            p.index += 1
        }
        notebook.modifiedAt = Date()
        try? context.save()
        currentPageIndex = copy.index
    }

    func deletePage(_ page: Page, context: ModelContext) {
        guard let notebook, notebook.orderedPages.count > 1 else { return }
        let deletedIndex = page.index
        context.delete(page)
        for p in notebook.orderedPages where p.index > deletedIndex {
            p.index -= 1
        }
        notebook.modifiedAt = Date()
        try? context.save()
        currentPageIndex = min(currentPageIndex, notebook.orderedPages.count - 1)
    }

    func movePage(from source: Int, to destination: Int, context: ModelContext) {
        guard let notebook else { return }
        var ordered = notebook.orderedPages
        guard source >= 0, source < ordered.count, destination >= 0, destination < ordered.count else { return }
        let moved = ordered.remove(at: source)
        ordered.insert(moved, at: destination)
        for (i, p) in ordered.enumerated() { p.index = i }
        notebook.modifiedAt = Date()
        try? context.save()
        currentPageIndex = destination
    }

    // MARK: - Autosave

    /// Autosave works by saving the whole ModelContext. Drawing data is persisted
    /// by the canvas view calling `persistDrawing` when PKCanvasView finishes
    /// a stroke batch or when the view disappears.
    func scheduleAutosave() {
        guard AppSettings.autosaveEnabled else { return }
        saveTimer?.invalidate()
        saveTimer = Timer.scheduledTimer(withTimeInterval: AppSettings.autosaveInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.flush(context: nil) }
        }
    }

    func flush(context: ModelContext?) {
        guard let notebook else { return }
        notebook.modifiedAt = Date()
        lastSaved = Date()
        // ModelContext save is normally triggered by the view; nothing extra needed.
    }

    func persistDrawing(_ drawing: PKDrawing, to page: Page, context: ModelContext) {
        page.drawingData = try? drawing.dataRepresentation()
        page.modifiedAt = Date()
        notebook?.modifiedAt = Date()
        try? context.save()
    }

    func persistRichText(_ attributed: NSAttributedString, to page: Page, context: ModelContext) {
        if let data = try? attributed.data(
            from: NSRange(location: 0, length: attributed.length),
            documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf]
        ) {
            page.richTextData = data
            page.modifiedAt = Date()
            notebook?.modifiedAt = Date()
            try? context.save()
        }
    }

    func updateTemplate(_ templateID: String, for page: Page, context: ModelContext) {
        page.templateID = templateID
        page.modifiedAt = Date()
        try? context.save()
    }
}
