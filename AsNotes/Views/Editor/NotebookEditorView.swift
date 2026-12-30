import SwiftUI
import SwiftData
import PencilKit
import PhotosUI
import UniformTypeIdentifiers
import PDFKit

/// The notebook editor: paginated pages or infinite canvas, tools, pages, audio, export.
struct NotebookEditorView: View {
    let notebookID: UUID

    @Query private var notebooks: [Notebook]
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var dependencies: AppDependencies
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel = NotebookViewModel()
    @StateObject private var canvasRegistry = CanvasRegistry()

    @State private var showToolSettings = false
    @State private var showTemplatePicker = false
    @State private var showPageStrip = false
    @State private var showExportSheet = false
    @State private var exportedURL: URL?
    @State private var showShareSheet = false
    @State private var showRecordingBar = false
    @State private var showPDFImporter = false
    @State private var showImageImporter = false
    @State private var showImageSourceDialog = false
    @State private var showPhotoPicker = false
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var showShapeMenu = false
    @State private var selectedPageIndex = 0

    init(notebookID: UUID) {
        self.notebookID = notebookID
        _notebooks = Query(filter: #Predicate<Notebook> { $0.id == notebookID })
    }

    private var notebook: Notebook? { notebooks.first }

    var body: some View {
        Group {
            if let notebook {
                editorContent(notebook)
            } else {
                ProgressView()
            }
        }
        .navigationTitle(notebook?.title ?? "Notebook")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { editorToolbar }
        .onAppear {
            if let notebook { viewModel.attach(notebook) }
        }
        .onDisappear {
            // Flush any pending drawing persist and refresh OCR for the last page.
            if let canvas = canvasRegistry.activeCanvas, let page = currentPage {
                viewModel.persistDrawing(canvas.drawing, to: page, context: context)
            }
            if let page = currentPage, let notebook {
                reindexOCR(page: page, notebook: notebook)
            }
        }
        .onChange(of: selectedPageIndex) { _, _ in
            if let page = currentPage, let notebook {
                reindexOCR(page: page, notebook: notebook)
            }
        }
        .sheet(isPresented: $showToolSettings) {
            ToolSettingsBar(viewModel: viewModel, isPresented: $showToolSettings)
                .presentationDetents([.height(340)])
        }
        .sheet(isPresented: $showTemplatePicker) {
            TemplatePickerSheet { templateID in
                if let page = currentPage {
                    viewModel.updateTemplate(templateID, for: page, context: context)
                }
                showTemplatePicker = false
            }
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showExportSheet) {
            if let notebook {
                ExportSheet(notebook: notebook, dependencies: dependencies) { url in
                    exportedURL = url
                    showShareSheet = true
                }
                .presentationDetents([.medium])
            }
        }
        .sheet(isPresented: $showShareSheet) {
            if let url = exportedURL {
                ShareSheet(items: [url])
            }
        }
        .fileImporter(isPresented: $showPDFImporter, allowedContentTypes: [.pdf]) { result in
            handlePDFImport(result)
        }
        .fileImporter(isPresented: $showImageImporter, allowedContentTypes: [.image]) { result in
            handleImageImport(result)
        }
        .onChange(of: photoPickerItem) { _, item in
            guard let item else { return }
            Task { await importPhoto(item) }
        }
        .confirmationDialog("Insert Image", isPresented: $showImageSourceDialog) {
            Button("Photo Library") { showPhotoPicker = true }
            Button("From Files") { showImageImporter = true }
            Button("Cancel", role: .cancel) {}
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoPickerItem, matching: .images)
        .confirmationDialog("Insert Shape", isPresented: $showShapeMenu) {
            ForEach(ShapeKind.allCases) { shape in
                Button(shape.title) { insertShape(shape) }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var currentPage: Page? {
        guard let notebook else { return nil }
        let pages = notebook.orderedPages
        guard selectedPageIndex >= 0, selectedPageIndex < pages.count else { return pages.first }
        return pages[selectedPageIndex]
    }

    @ViewBuilder
    private func editorContent(_ notebook: Notebook) -> some View {
        if notebook.kind == .infinite {
            InfiniteCanvasView(notebook: notebook, viewModel: viewModel)
                .safeAreaInset(edge: .bottom) { bottomChrome }
        } else {
            VStack(spacing: 0) {
                TabView(selection: $selectedPageIndex) {
                    ForEach(Array(notebook.orderedPages.enumerated()), id: \.element.id) { index, page in
                        CanvasPageView(
                            page: page,
                            notebook: notebook,
                            viewModel: viewModel,
                            canvasRegistry: canvasRegistry
                        )
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                if showPageStrip {
                    PageStripView(
                        pages: notebook.orderedPages,
                        currentIndex: $selectedPageIndex,
                        onAddPage: {
                            viewModel.addPage(after: selectedPageIndex,
                                              templateID: AppSettings.defaultTemplateID,
                                              context: context)
                        },
                        onDuplicate: { viewModel.duplicatePage($0, context: context) },
                        onDelete: { viewModel.deletePage($0, context: context) }
                    )
                }

                bottomChrome
            }
        }
    }

    private var bottomChrome: some View {
        VStack(spacing: 0) {
            if viewModel.isRecording || showRecordingBar {
                if let notebook {
                    RecordingBar(notebook: notebook, dependencies: dependencies, viewModel: viewModel)
                }
            }
            EditorToolbar(
                viewModel: viewModel,
                canvasRegistry: canvasRegistry,
                showToolSettings: $showToolSettings,
                showTemplatePicker: $showTemplatePicker,
                showExportSheet: $showExportSheet,
                showRecordingControls: $showRecordingBar
            )
        }
        .onChange(of: viewModel.currentTool) { _, tool in
            handleToolSelection(tool)
        }
    }

    @ToolbarContentBuilder
    private var editorToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button { dismiss() } label: { Image(systemName: "chevron.left") }
                .accessibilityLabel("Back to library")
        }
        ToolbarItem(placement: .principal) {
            if let notebook {
                VStack(spacing: 0) {
                    Text(notebook.title).font(.headline).lineLimit(1)
                    if let saved = viewModel.lastSaved {
                        Text("Saved \(saved, style: .time)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Button { showPageStrip.toggle() } label: {
                    Label(showPageStrip ? "Hide Pages" : "Show Pages", systemImage: "rectangle.stack")
                }
                Button { showRecordingBar.toggle() } label: {
                    Label("Audio Recording", systemImage: "waveform")
                }
                Button { showPDFImporter = true } label: {
                    Label("Import PDF", systemImage: "doc.richtext")
                }
                Divider()
                Button { showExportSheet = true } label: {
                    Label("Export…", systemImage: "square.and.arrow.up")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .accessibilityLabel("Notebook options")
        }
    }

    // MARK: - Tool actions

    private func handleToolSelection(_ tool: DrawingTool) {
        switch tool {
        case .image:
            showImageSourceDialog = true
        case .shapes:
            showShapeMenu = true
        default:
            break
        }
    }

    // MARK: - Imports

    private func handlePDFImport(_ result: Result<URL, Error>) {
        guard case .success(let url) = result, let notebook else { return }
        do {
            let service = PDFService(storage: dependencies.fileStorage)
            let fileName = try service.importPDF(from: url, notebookID: notebook.id)
            let doc = PDFDocument(url: url)
            let count = min(doc?.pageCount ?? 1, 50)
            for i in 0..<count {
                let page = Page(index: notebook.orderedPages.count + i, notebook: notebook,
                                templateID: PaperTemplate.blank.id)
                page.pdfFileName = fileName
                page.pdfPageIndex = i
                context.insert(page)
            }
            try? context.save()
        } catch {
            viewModel.errorMessage = error.localizedDescription
        }
    }

    private func handleImageImport(_ result: Result<URL, Error>) {
        guard case .success(let url) = result, let notebook, let page = currentPage else { return }
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            let ext = url.pathExtension.isEmpty ? "png" : url.pathExtension
            let name = FileStorage.uniqueFileName(prefix: "img", ext: ext)
            _ = try dependencies.fileStorage.save(data, named: name, in: notebook.id)
            page.imageFileNames = page.imageFileNames + [name]
            page.modifiedAt = Date()
            try? context.save()
        } catch {
            viewModel.errorMessage = error.localizedDescription
        }
    }

    private func importPhoto(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let notebook, let page = currentPage else { return }
        do {
            let type = item.supportedContentTypes.first
            let ext = type?.preferredFilenameExtension ?? "jpg"
            let name = FileStorage.uniqueFileName(prefix: "img", ext: ext)
            _ = try dependencies.fileStorage.save(data, named: name, in: notebook.id)
            await MainActor.run {
                page.imageFileNames = page.imageFileNames + [name]
                page.modifiedAt = Date()
                try? context.save()
            }
        } catch {
            await MainActor.run { viewModel.errorMessage = error.localizedDescription }
        }
    }

    // MARK: - OCR indexing

    /// Renders the page and runs on-device OCR, caching text on the page model.
    private func reindexOCR(page: Page, notebook: Notebook) {
        let image = dependencies.exportService.image(for: page, notebook: notebook, scale: 1)
        let pageID = page.id
        dependencies.ocrService.recognizeText(in: image) { text in
            Task { @MainActor in
                let descriptor = FetchDescriptor<Page>(predicate: #Predicate { $0.id == pageID })
                if let p = try? context.fetch(descriptor).first, p.ocrText != text {
                    p.ocrText = text
                    try? context.save()
                }
            }
        }
    }

    // MARK: - Shapes

    private func insertShape(_ shape: ShapeKind) {
        guard let page = currentPage, let canvas = canvasRegistry.activeCanvas else { return }
        let rect = CGRect(x: canvas.bounds.midX - 60, y: canvas.bounds.midY - 60, width: 120, height: 120)
        if let drawing = ShapeRenderer.drawing(for: shape, in: rect, style: viewModel.style(for: .pen)) {
            canvas.drawing = canvas.drawing.appending(drawing)
            viewModel.persistDrawing(canvas.drawing, to: page, context: context)
        }
    }
}
