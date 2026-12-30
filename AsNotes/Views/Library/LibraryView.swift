import SwiftUI
import SwiftData

/// The library root: sidebar (folders + smart lists) and notebook detail.
struct LibraryView: View {
    @StateObject private var viewModel = LibraryViewModel()
    @Environment(\.modelContext) private var context

    @State private var showNewNotebookSheet = false
    @State private var showNewFolderAlert = false
    @State private var newFolderName = ""
    @State private var renameTarget: Folder?
    @State private var renameText = ""
    @State private var notebookToRename: Notebook?
    @State private var notebookRenameText = ""
    @State private var notebookToMove: Notebook?
    @State private var showSettings = false

    var body: some View {
        NavigationSplitView {
            FolderSidebarView(
                viewModel: viewModel,
                onNewFolder: { showNewFolderAlert = true },
                onRenameFolder: { folder in
                    renameTarget = folder
                    renameText = folder.name
                },
                onDeleteFolder: { folder in
                    viewModel.deleteFolder(folder, context: context)
                }
            )
            .navigationTitle("AsNotes")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
        } detail: {
            NotebookBrowserView(
                viewModel: viewModel,
                onRenameNotebook: { notebook in
                    notebookToRename = notebook
                    notebookRenameText = notebook.title
                },
                onMoveNotebook: { notebook in notebookToMove = notebook }
            )
                .navigationTitle(viewModel.selectedFolder?.name ?? "All Notes")
                .toolbar { detailToolbar }
                .searchable(text: $viewModel.searchText, prompt: "Search notebooks")
                .searchSuggestions {
                    ForEach(AppSettings.recentSearches, id: \.self) { term in
                        Text(term).searchCompletion(term)
                    }
                }
                .onSubmit(of: .search) {
                    AppSettings.recordSearch(viewModel.searchText)
                }
        }
        .sheet(isPresented: $showNewNotebookSheet) {
            NewNotebookSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .alert("New Folder", isPresented: $showNewFolderAlert) {
            TextField("Folder name", text: $newFolderName)
            Button("Cancel", role: .cancel) { newFolderName = "" }
            Button("Create") {
                _ = viewModel.createFolder(name: newFolderName, context: context)
                newFolderName = ""
            }
        }
        .alert("Rename Folder", isPresented: Binding(
            get: { renameTarget != nil },
            set: { if !$0 { renameTarget = nil } }
        )) {
            TextField("Folder name", text: $renameText)
            Button("Cancel", role: .cancel) {}
            Button("Rename") {
                if let folder = renameTarget {
                    viewModel.renameFolder(folder, to: renameText, context: context)
                }
            }
        }
        .alert("Rename Notebook", isPresented: Binding(
            get: { notebookToRename != nil },
            set: { if !$0 { notebookToRename = nil } }
        )) {
            TextField("Notebook name", text: $notebookRenameText)
            Button("Cancel", role: .cancel) {}
            Button("Rename") {
                if let notebook = notebookToRename {
                    viewModel.renameNotebook(notebook, to: notebookRenameText, context: context)
                }
            }
        }
        .sheet(isPresented: Binding(
            get: { notebookToMove != nil },
            set: { if !$0 { notebookToMove = nil } }
        )) {
            if let notebook = notebookToMove {
                MoveNotebookSheet(notebook: notebook) { folder in
                    viewModel.moveNotebook(notebook, to: folder, context: context)
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var detailToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            if viewModel.selectionMode {
                Button {
                    viewModel.deleteSelected(context: context)
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(Color.AsNotes.danger)
                }
                .accessibilityLabel("Delete selected")
                Button("Done") {
                    viewModel.selectionMode = false
                    viewModel.selectedNotebookIDs.removeAll()
                }
            } else {
                Button {
                    viewModel.isGridLayout.toggle()
                } label: {
                    Image(systemName: viewModel.isGridLayout ? "list.bullet" : "square.grid.2x2")
                }
                .accessibilityLabel(viewModel.isGridLayout ? "Switch to list view" : "Switch to grid view")

                Menu {
                    Picker("Sort", selection: $viewModel.sortOption) {
                        ForEach(LibraryViewModel.SortOption.allCases) { option in
                            Text(option.displayName).tag(option)
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }
                .accessibilityLabel("Sort options")

                Button {
                    viewModel.selectionMode = true
                } label: {
                    Image(systemName: "checkmark.circle")
                }
                .accessibilityLabel("Select notebooks")

                Button {
                    showNewNotebookSheet = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("New notebook")
            }
        }
    }
}

/// Sidebar listing smart collections and folders.
private struct FolderSidebarView: View {
    @ObservedObject var viewModel: LibraryViewModel
    var onNewFolder: () -> Void
    var onRenameFolder: (Folder) -> Void
    var onDeleteFolder: (Folder) -> Void

    @Query(sort: \Folder.name) private var folders: [Folder]
    @Environment(\.modelContext) private var context

    var body: some View {
        List {
            Section {
                sidebarButton("All Notes", icon: "book.closed", isSelected: viewModel.selectedFolder == nil && !viewModel.showingFavorites) {
                    viewModel.showingFavorites = false
                    viewModel.selectedFolder = nil
                }
                sidebarButton("Favorites", icon: "star", isSelected: viewModel.showingFavorites) {
                    viewModel.showingFavorites = true
                    viewModel.selectedFolder = nil
                }
            }

            Section("Folders") {
                ForEach(folders, id: \.id) { folder in
                    HStack {
                        sidebarButton(folder.name, icon: "folder",
                                      isSelected: !viewModel.showingFavorites && viewModel.selectedFolder?.id == folder.id) {
                            viewModel.showingFavorites = false
                            viewModel.selectedFolder = folder
                        }
                        Spacer()
                        Menu {
                            Button("Rename") { onRenameFolder(folder) }
                            Button("Delete", role: .destructive) {
                                onDeleteFolder(folder)
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityLabel("Folder actions")
                    }
                }
                Button(action: onNewFolder) {
                    Label("New Folder", systemImage: "folder.badge.plus")
                }
            }
        }
        .listStyle(.sidebar)
    }

    private func sidebarButton(_ title: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .foregroundStyle(isSelected ? Color.AsNotes.accent : Color.primary)
                .fontWeight(isSelected ? .semibold : .regular)
        }
        .buttonStyle(.plain)
    }
}
