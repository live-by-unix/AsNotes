import Foundation
import SwiftData
import SwiftUI

/// Drives the library: folders, notebooks, sorting, selection, and mutations.
@MainActor
final class LibraryViewModel: ObservableObject {
    enum SortOption: String, CaseIterable, Identifiable {
        case name, created, modified
        var id: String { rawValue }
        var displayName: String {
            switch self {
            case .name: return "Name"
            case .created: return "Date Created"
            case .modified: return "Date Modified"
            }
        }
    }

    @Published var selectedFolder: Folder?
    @Published var showingFavorites = false
    @Published var sortOption: SortOption = .modified
    @Published var isGridLayout = true
    @Published var selectionMode = false
    @Published var selectedNotebookIDs: Set<UUID> = []
    @Published var searchText = ""

    // MARK: - Queries

    func notebooks(in context: ModelContext) -> [Notebook] {
        let descriptor = FetchDescriptor<Notebook>(
            predicate: #Predicate { $0.folder?.id == selectedFolder?.id },
            sortBy: [SortDescriptor(\.modifiedAt, order: .reverse)]
        )
        let all = (try? context.fetch(descriptor)) ?? []
        return sort(all)
    }

    func subfolders(in context: ModelContext) -> [Folder] {
        let descriptor = FetchDescriptor<Folder>(
            predicate: #Predicate { $0.parentFolder?.id == selectedFolder?.id },
            sortBy: [SortDescriptor(\.name)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func favoriteNotebooks(in context: ModelContext) -> [Notebook] {
        let descriptor = FetchDescriptor<Notebook>(
            predicate: #Predicate { $0.isFavorite },
            sortBy: [SortDescriptor(\.modifiedAt, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func recentlyOpened(in context: ModelContext, limit: Int = 6) -> [Notebook] {
        let descriptor = FetchDescriptor<Notebook>(
            sortBy: [SortDescriptor(\.modifiedAt, order: .reverse)]
        )
        return Array(((try? context.fetch(descriptor)) ?? []).prefix(limit))
    }

    func allNotebooks(in context: ModelContext) -> [Notebook] {
        let descriptor = FetchDescriptor<Notebook>(sortBy: [SortDescriptor(\.title)])
        return (try? context.fetch(descriptor)) ?? []
    }

    private func sort(_ notebooks: [Notebook]) -> [Notebook] {
        switch sortOption {
        case .name:
            return notebooks.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        case .created:
            return notebooks.sorted { $0.createdAt > $1.createdAt }
        case .modified:
            return notebooks.sorted { $0.modifiedAt > $1.modifiedAt }
        }
    }

    // MARK: - Mutations

    func createNotebook(title: String = "Untitled", kind: NotebookKind = .paginated, context: ModelContext) -> Notebook {
        let notebook = Notebook(title: title, kind: kind, folder: selectedFolder)
        context.insert(notebook)
        if kind == .paginated {
            let page = Page(index: 0, notebook: notebook, templateID: AppSettings.defaultTemplateID)
            context.insert(page)
            notebook.pages = [page]
        } else {
            let canvas = Page(index: 0, notebook: notebook, templateID: PaperTemplate.blank.id)
            context.insert(canvas)
            notebook.pages = [canvas]
        }
        try? context.save()
        return notebook
    }

    func createFolder(name: String, context: ModelContext) -> Folder {
        let folder = Folder(name: name, parent: selectedFolder)
        context.insert(folder)
        try? context.save()
        return folder
    }

    func renameNotebook(_ notebook: Notebook, to title: String, context: ModelContext) {
        notebook.title = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Untitled" : title
        notebook.modifiedAt = Date()
        try? context.save()
    }

    func renameFolder(_ folder: Folder, to name: String, context: ModelContext) {
        folder.name = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Untitled" : name
        folder.modifiedAt = Date()
        try? context.save()
    }

    func toggleFavorite(_ notebook: Notebook, context: ModelContext) {
        notebook.isFavorite.toggle()
        try? context.save()
    }

    func duplicateNotebook(_ notebook: Notebook, context: ModelContext) {
        let copy = Notebook(
            title: "\(notebook.title) Copy",
            kind: notebook.kind,
            folder: notebook.folder
        )
        copy.coverColorHex = notebook.coverColorHex
        copy.coverSymbol = notebook.coverSymbol
        copy.templateID = notebook.templateID
        copy.isFavorite = false
        context.insert(copy)
        for page in notebook.orderedPages {
            let pageCopy = Page(index: page.index, notebook: copy, templateID: page.templateID)
            pageCopy.drawingData = page.drawingData
            pageCopy.richTextData = page.richTextData
            pageCopy.imageFileNames = page.imageFileNames
            pageCopy.pdfFileName = page.pdfFileName
            pageCopy.pdfPageIndex = page.pdfPageIndex
            context.insert(pageCopy)
        }
        let descriptor = FetchDescriptor<Page>(predicate: #Predicate { $0.notebook?.id == copy.id })
        copy.pages = (try? context.fetch(descriptor))?.sorted { $0.index < $1.index }
        try? context.save()
    }

    func deleteNotebook(_ notebook: Notebook, context: ModelContext) {
        context.delete(notebook)
        try? context.save()
    }

    func moveNotebook(_ notebook: Notebook, to folder: Folder?, context: ModelContext) {
        notebook.folder = folder
        notebook.modifiedAt = Date()
        try? context.save()
    }

    func deleteFolder(_ folder: Folder, context: ModelContext) {
        // Move children up to parent rather than deleting content.
        for sub in folder.subfolders ?? [] { sub.parentFolder = folder.parentFolder }
        for nb in folder.notebooks ?? [] { nb.folder = folder.parentFolder }
        context.delete(folder)
        try? context.save()
    }

    func deleteSelected(context: ModelContext) {
        for id in selectedNotebookIDs {
            let descriptor = FetchDescriptor<Notebook>(predicate: #Predicate { $0.id == id })
            if let nb = try? context.fetch(descriptor).first {
                context.delete(nb)
            }
        }
        selectedNotebookIDs.removeAll()
        selectionMode = false
        try? context.save()
    }
}
