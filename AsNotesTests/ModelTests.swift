import XCTest
import SwiftData
import PencilKit
@testable import AsNotes

@MainActor
final class ModelTests: XCTestCase {
    var container: ModelContainer!
    var context: ModelContext!

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: AsDataModel.schema, configurations: config)
        context = ModelContext(container)
    }

    func testCreateNotebookWithPage() throws {
        let notebook = LibraryViewModel().createNotebook(title: "Test", kind: .paginated, context: context)
        XCTAssertEqual(notebook.title, "Test")
        XCTAssertEqual(notebook.kind, .paginated)
        XCTAssertEqual(notebook.orderedPages.count, 1)
        XCTAssertEqual(notebook.orderedPages.first?.index, 0)
    }

    func testCreateInfiniteNotebookHasCanvasPage() throws {
        let notebook = LibraryViewModel().createNotebook(title: "Canvas", kind: .infinite, context: context)
        XCTAssertEqual(notebook.kind, .infinite)
        XCTAssertEqual(notebook.orderedPages.count, 1)
    }

    func testFolderOrganization() throws {
        let vm = LibraryViewModel()
        let folder = vm.createFolder(name: "Work", context: context)
        let notebook = vm.createNotebook(title: "Meeting", context: context)
        vm.moveNotebook(notebook, to: folder, context: context)
        XCTAssertEqual(notebook.folder?.id, folder.id)
        XCTAssertTrue((folder.notebooks ?? []).contains { $0.id == notebook.id })
    }

    func testPageAddDuplicateDelete() throws {
        let lib = LibraryViewModel()
        let notebook = lib.createNotebook(title: "Pages", context: context)
        let vm = NotebookViewModel()
        vm.attach(notebook)

        vm.addPage(after: 0, templateID: PaperTemplate.ruled.id, context: context)
        XCTAssertEqual(notebook.orderedPages.count, 2)
        XCTAssertEqual(notebook.orderedPages[1].templateID, PaperTemplate.ruled.id)

        let page = notebook.orderedPages[0]
        vm.duplicatePage(page, context: context)
        XCTAssertEqual(notebook.orderedPages.count, 3)
        XCTAssertEqual(notebook.orderedPages.map(\.index), [0, 1, 2])

        vm.deletePage(notebook.orderedPages[1], context: context)
        XCTAssertEqual(notebook.orderedPages.count, 2)
        XCTAssertEqual(notebook.orderedPages.map(\.index), [0, 1])
    }

    func testDrawingSerializationRoundTrip() throws {
        let lib = LibraryViewModel()
        let notebook = lib.createNotebook(title: "Draw", context: context)
        let vm = NotebookViewModel()
        vm.attach(notebook)
        let page = notebook.orderedPages[0]

        let drawing = PKDrawing()
        vm.persistDrawing(drawing, to: page, context: context)
        XCTAssertNotNil(page.drawingData)

        let restored = try PKDrawing(data: page.drawingData!)
        XCTAssertEqual(restored.strokes.count, drawing.strokes.count)
    }

    func testRichTextPersistence() throws {
        let lib = LibraryViewModel()
        let notebook = lib.createNotebook(title: "Text", context: context)
        let vm = NotebookViewModel()
        vm.attach(notebook)
        let page = notebook.orderedPages[0]

        let attr = NSAttributedString(string: "Hello AsNotes")
        vm.persistRichText(attr, to: page, context: context)
        XCTAssertNotNil(page.richTextData)

        let data = page.richTextData!
        let restored = try NSAttributedString(data: data,
                                              options: [.documentType: NSAttributedString.DocumentType.rtf],
                                              documentAttributes: nil)
        XCTAssertEqual(restored.string, "Hello AsNotes")
    }

    func testSearchFindsNotebookTitle() throws {
        let lib = LibraryViewModel()
        _ = lib.createNotebook(title: "Quantum Physics", context: context)
        _ = lib.createNotebook(title: "Groceries", context: context)

        let service = SearchService(storage: FileStorage())
        let results = service.search("quantum", context: context)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.title, "Quantum Physics")
    }

    func testSearchFindsOCRText() throws {
        let lib = LibraryViewModel()
        let notebook = lib.createNotebook(title: "Scan", context: context)
        let page = notebook.orderedPages[0]
        page.ocrText = "handwritten lecture notes"
        try? context.save()

        let service = SearchService(storage: FileStorage())
        let results = service.search("lecture", context: context)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.notebookID, notebook.id)
    }

    func testDuplicateNotebook() throws {
        let lib = LibraryViewModel()
        let notebook = lib.createNotebook(title: "Original", context: context)
        lib.duplicateNotebook(notebook, context: context)

        let descriptor = FetchDescriptor<Notebook>()
        let all = try context.fetch(descriptor)
        XCTAssertEqual(all.count, 2)
        let copy = all.first { $0.title.contains("Copy") }
        XCTAssertNotNil(copy)
        XCTAssertEqual(copy?.orderedPages.count, 1)
    }

    func testFileStorageRoundTrip() throws {
        let storage = FileStorage()
        let id = UUID()
        let data = Data("hello".utf8)
        let name = try storage.save(data, named: "test.txt", in: id)
        XCTAssertEqual(try storage.data(forFile: name, in: id), data)
        storage.delete(name, in: id)
        XCTAssertThrowsError(try storage.data(forFile: name, in: id))
    }

    func testTemplateCatalog() {
        XCTAssertEqual(PaperTemplate.all.count, 9)
        XCTAssertEqual(PaperTemplate.template(id: "ruled").name, "Ruled")
        XCTAssertEqual(PaperTemplate.template(id: "nonexistent").id, PaperTemplate.blank.id)
    }
}
