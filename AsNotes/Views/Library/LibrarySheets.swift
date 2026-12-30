import SwiftUI
import SwiftData

/// Sheet for creating a new notebook (paginated or infinite canvas).
struct NewNotebookSheet: View {
    @ObservedObject var viewModel: LibraryViewModel
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var kind: NotebookKind = .paginated

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Notebook title", text: $title)
                }
                Section("Type") {
                    Picker("Type", selection: $kind) {
                        ForEach(NotebookKind.allCases) { k in
                            Text(k.displayName).tag(k)
                        }
                    }
                    .pickerStyle(.inline)
                }
            }
            .navigationTitle("New Notebook")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        _ = viewModel.createNotebook(
                            title: title.isEmpty ? "Untitled" : title,
                            kind: kind,
                            context: context
                        )
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

/// Sheet for moving a notebook into a folder.
struct MoveNotebookSheet: View {
    let notebook: Notebook
    var onMove: (Folder?) -> Void

    @Query(sort: \Folder.name) private var folders: [Folder]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Button("No Folder") {
                    onMove(nil)
                    dismiss()
                }
                ForEach(folders, id: \.id) { folder in
                    Button(folder.name) {
                        onMove(folder)
                        dismiss()
                    }
                }
            }
            .navigationTitle("Move “\(notebook.title)”")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
