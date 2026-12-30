import Foundation
import SwiftData

/// The kind of notebook canvas.
enum NotebookKind: String, Codable, CaseIterable, Identifiable {
    case paginated
    case infinite
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .paginated: return "Notebook"
        case .infinite: return "Infinite Canvas"
        }
    }
}

/// A notebook is a collection of pages (paginated) or a single unbounded canvas.
@Model
final class Notebook {
    var id: UUID = UUID()
    var title: String = "Untitled"
    var kindRaw: String = NotebookKind.paginated.rawValue
    var coverColorHex: String = "#5B8DEF"
    var coverSymbol: String = "book.fill"
    var templateID: String = PaperTemplate.blank.id
    var isFavorite: Bool = false
    var sortIndex: Int = 0
    var createdAt: Date = Date()
    var modifiedAt: Date = Date()

    /// Persisted viewport/zoom state for infinite canvases.
    var canvasViewportData: Data? = nil

    @Relationship(deleteRule: .cascade, inverse: \Page.notebook)
    var pages: [Page]? = []

    @Relationship(deleteRule: .nullify, inverse: \Folder.notebooks)
    var folder: Folder? = nil

    @Relationship(deleteRule: .cascade, inverse: \AudioRecording.notebook)
    var recordings: [AudioRecording]? = []

    var kind: NotebookKind {
        get { NotebookKind(rawValue: kindRaw) ?? .paginated }
        set { kindRaw = newValue.rawValue }
    }

    init(title: String = "Untitled", kind: NotebookKind = .paginated, folder: Folder? = nil) {
        self.title = title
        self.kind = kind
        self.folder = folder
        self.sortIndex = Int(Date().timeIntervalSince1970)
    }

    /// Sorted pages by index.
    var orderedPages: [Page] {
        (pages ?? []).sorted { $0.index < $1.index }
    }
}
