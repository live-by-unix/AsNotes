import Foundation
import SwiftData

/// One row of unified search results.
struct SearchResult: Identifiable, Hashable {
    enum Kind: String {
        case notebook, folder
    }
    let id: UUID
    let kind: Kind
    let title: String
    let subtitle: String
    let notebookID: UUID?
}

/// Searches notebooks, folders, and page content (typed text + OCR text).
struct SearchService {
    private let storage: FileStorage

    init(storage: FileStorage) {
        self.storage = storage
    }

    @MainActor
    func search(_ query: String, context: ModelContext) -> [SearchResult] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let lowered = trimmed.lowercased()

        var results: [SearchResult] = []

        let notebookDescriptor = FetchDescriptor<Notebook>()
        if let notebooks = try? context.fetch(notebookDescriptor) {
            for notebook in notebooks {
                var matchedPages = 0
                for page in notebook.orderedPages {
                    if pageMatches(page, query: lowered) { matchedPages += 1 }
                }
                if notebook.title.lowercased().contains(lowered) {
                    results.append(SearchResult(
                        id: notebook.id, kind: .notebook, title: notebook.title,
                        subtitle: notebook.kind.displayName, notebookID: notebook.id
                    ))
                } else if matchedPages > 0 {
                    results.append(SearchResult(
                        id: notebook.id, kind: .notebook, title: notebook.title,
                        subtitle: "\(matchedPages) matching page\(matchedPages == 1 ? "" : "s")",
                        notebookID: notebook.id
                    ))
                }
            }
        }

        let folderDescriptor = FetchDescriptor<Folder>()
        if let folders = try? context.fetch(folderDescriptor) {
            for folder in folders where folder.name.lowercased().contains(lowered) {
                results.append(SearchResult(
                    id: folder.id, kind: .folder, title: folder.name,
                    subtitle: "Folder", notebookID: nil
                ))
            }
        }

        return results
    }

    private func pageMatches(_ page: Page, query: String) -> Bool {
        if page.ocrText.lowercased().contains(query) { return true }
        if let data = page.richTextData,
           let attr = try? NSAttributedString(data: data, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil),
           attr.string.lowercased().contains(query) { return true }
        return false
    }
}
