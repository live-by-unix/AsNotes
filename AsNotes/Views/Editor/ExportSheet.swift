import SwiftUI
import SwiftData

/// Sheet for exporting a notebook or its pages.
struct ExportSheet: View {
    let notebook: Notebook?
    let dependencies: AppDependencies
    var onExported: (URL) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var format: ExportService.ExportFormat = .pdf
    @State private var scope = ExportScope.notebook
    @State private var isWorking = false
    @State private var errorMessage: String?

    enum ExportScope: String, CaseIterable, Identifiable {
        case notebook = "Whole Notebook"
        case currentPage = "Current Page"
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Format") {
                    Picker("Format", selection: $format) {
                        Text("PDF").tag(ExportService.ExportFormat.pdf)
                        Text("PNG").tag(ExportService.ExportFormat.png)
                        Text("JPEG").tag(ExportService.ExportFormat.jpeg)
                    }
                    .pickerStyle(.segmented)
                }
                Section("Content") {
                    Picker("Content", selection: $scope) {
                        ForEach(ExportScope.allCases) { Text($0.rawValue).tag($0) }
                    }
                }
                if let errorMessage {
                    Section { Text(errorMessage).foregroundStyle(Color.AsNotes.danger) }
                }
            }
            .navigationTitle("Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isWorking ? "Working…" : "Export") { performExport() }
                        .disabled(isWorking || notebook == nil)
                }
            }
        }
    }

    private func performExport() {
        guard let notebook else { return }
        isWorking = true
        defer { isWorking = false }
        let service = dependencies.exportService
        let pages = scope == .currentPage ? Array(notebook.orderedPages.prefix(1)) : notebook.orderedPages
        let safeTitle = notebook.title.replacingOccurrences(of: " ", with: "-")

        do {
            switch format {
            case .pdf:
                let url = service.temporaryFileURL(name: safeTitle, ext: "pdf")
                try service.exportPDF(pages: pages, notebook: notebook, to: url)
                onExported(url)
            case .png, .jpeg:
                // For multi-page, export first page image; PNG/JPEG are single-page formats.
                guard let page = pages.first else { return }
                let ext = format == .png ? "png" : "jpg"
                let url = service.temporaryFileURL(name: safeTitle, ext: ext)
                try service.exportImage(page: page, notebook: notebook, format: format, to: url)
                onExported(url)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
