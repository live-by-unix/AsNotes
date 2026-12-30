import SwiftUI
import SwiftData

/// Detail column of the library: grid or list of notebooks with context menus.
struct NotebookBrowserView: View {
    @ObservedObject var viewModel: LibraryViewModel
    var onRenameNotebook: (Notebook) -> Void
    var onMoveNotebook: (Notebook) -> Void

    @Environment(\.modelContext) private var context
    @EnvironmentObject private var dependencies: AppDependencies

    @Query(sort: \Folder.name) private var allFolders: [Folder]

    private var notebooks: [Notebook] {
        if viewModel.showingFavorites {
            let descriptor = FetchDescriptor<Notebook>(
                predicate: #Predicate { $0.isFavorite },
                sortBy: [SortDescriptor(\.modifiedAt, order: .reverse)]
            )
            return (try? context.fetch(descriptor)) ?? []
        }
        return viewModel.notebooks(in: context)
    }

    private var filtered: [Notebook] {
        let query = viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return notebooks }
        // Search across titles, typed text, and handwriting OCR.
        let results = dependencies.searchService.search(query, context: context)
        let ids = results.compactMap { $0.notebookID }
        // Search spans all notebooks, not just the current folder.
        let all = viewModel.allNotebooks(in: context)
        let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        var seen = Set<UUID>()
        return ids.compactMap { id in
            guard !seen.contains(id) else { return nil }
            seen.insert(id)
            return byID[id]
        }
    }

    var body: some View {
        Group {
            if filtered.isEmpty {
                EmptyStateView(
                    systemImage: "book.closed",
                    title: notebooks.isEmpty ? "No notebooks yet" : "No results",
                    message: notebooks.isEmpty
                        ? "Create your first notebook to start writing with Apple Pencil."
                        : "Try a different search term."
                )
            } else if viewModel.isGridLayout {
                grid
            } else {
                list
            }
        }
        .navigationDestination(for: UUID.self) { notebookID in
            NotebookEditorView(notebookID: notebookID)
        }
    }

    private var grid: some View {
        ScrollView {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 200, maximum: 280), spacing: Spacing.lg)],
                spacing: Spacing.lg
            ) {
                ForEach(filtered, id: \.id) { notebook in
                    NotebookCardView(
                        notebook: notebook,
                        isSelected: viewModel.selectedNotebookIDs.contains(notebook.id),
                        selectionMode: viewModel.selectionMode
                    )
                    .contextMenu { contextMenu(for: notebook) }
                }
            }
            .padding(Spacing.lg)
        }
    }

    private var list: some View {
        List {
            ForEach(filtered, id: \.id) { notebook in
                NotebookListRow(notebook: notebook, isSelected: viewModel.selectedNotebookIDs.contains(notebook.id))
                    .contentShape(Rectangle())
                    .contextMenu { contextMenu(for: notebook) }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            viewModel.deleteNotebook(notebook, context: context)
                        } label: { Label("Delete", systemImage: "trash") }
                        Button {
                            viewModel.toggleFavorite(notebook, context: context)
                        } label: {
                            Label(notebook.isFavorite ? "Unfavorite" : "Favorite",
                                  systemImage: notebook.isFavorite ? "star.slash" : "star")
                        }
                        .tint(.orange)
                    }
            }
        }
        .listStyle(.plain)
    }

    @ViewBuilder
    private func contextMenu(for notebook: Notebook) -> some View {
        Button { onRenameNotebook(notebook) } label: { Label("Rename", systemImage: "pencil") }
        Button { viewModel.toggleFavorite(notebook, context: context) } label: {
            Label(notebook.isFavorite ? "Remove Favorite" : "Favorite", systemImage: "star")
        }
        Button { viewModel.duplicateNotebook(notebook, context: context) } label: {
            Label("Duplicate", systemImage: "doc.on.doc")
        }
        Menu {
            Button("No Folder") { viewModel.moveNotebook(notebook, to: nil, context: context) }
            ForEach(allFolders, id: \.id) { folder in
                Button(folder.name) { viewModel.moveNotebook(notebook, to: folder, context: context) }
            }
        } label: { Label("Move to Folder", systemImage: "folder") }
        Button {
            if viewModel.selectedNotebookIDs.contains(notebook.id) {
                viewModel.selectedNotebookIDs.remove(notebook.id)
            } else {
                viewModel.selectionMode = true
                viewModel.selectedNotebookIDs.insert(notebook.id)
            }
        } label: {
            Label("Select", systemImage: "checkmark.circle")
        }
        Divider()
        Button(role: .destructive) {
            viewModel.deleteNotebook(notebook, context: context)
        } label: { Label("Delete", systemImage: "trash") }
    }
}

/// Grid card for a notebook.
struct NotebookCardView: View {
    let notebook: Notebook
    let isSelected: Bool
    let selectionMode: Bool

    var body: some View {
        NavigationLink(value: notebook.id) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: Radii.md)
                        .fill(Color(hex: notebook.coverColorHex))
                        .frame(height: 120)
                        .overlay {
                            Image(systemName: notebook.coverSymbol)
                                .font(.system(size: 34))
                                .foregroundStyle(.white.opacity(0.9))
                        }
                    if notebook.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.white)
                            .padding(Spacing.sm)
                    }
                }
                Text(notebook.title)
                    .font(.headline)
                    .lineLimit(1)
                Text("\(notebook.orderedPages.count) pages · \(Formatters.relative(notebook.modifiedAt))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(Spacing.sm)
            .background(
                RoundedRectangle(cornerRadius: Radii.lg)
                    .fill(Color.AsNotes.paper)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radii.lg)
                    .strokeBorder(isSelected ? Color.AsNotes.accent : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(notebook.title), \(notebook.kind.displayName)")
    }
}

/// List row for a notebook.
struct NotebookListRow: View {
    let notebook: Notebook
    let isSelected: Bool

    var body: some View {
        NavigationLink(value: notebook.id) {
            HStack(spacing: Spacing.md) {
                RoundedRectangle(cornerRadius: Radii.sm)
                    .fill(Color(hex: notebook.coverColorHex))
                    .frame(width: 40, height: 52)
                    .overlay {
                        Image(systemName: notebook.coverSymbol)
                            .foregroundStyle(.white)
                            .font(.callout)
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(notebook.title).font(.headline).lineLimit(1)
                    Text("\(notebook.kind.displayName) · \(notebook.orderedPages.count) pages")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if notebook.isFavorite {
                    Image(systemName: "star.fill").foregroundStyle(.orange).font(.caption)
                }
                Text(Formatters.relative(notebook.modifiedAt))
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
        .accessibilityElement(children: .combine)
    }
}
