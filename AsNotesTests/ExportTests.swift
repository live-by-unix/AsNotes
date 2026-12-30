import XCTest
import SwiftData
import PencilKit
@testable import AsNotes

@MainActor
final class ExportTests: XCTestCase {
    var container: ModelContainer!
    var context: ModelContext!

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: AsDataModel.schema, configurations: config)
        context = ModelContext(container)
    }

    func testPageImageRenders() throws {
        let lib = LibraryViewModel()
        let notebook = lib.createNotebook(title: "Export", context: context)
        let service = ExportService(storage: FileStorage())
        let page = notebook.orderedPages[0]
        let image = service.image(for: page, notebook: notebook, scale: 1)
        XCTAssertGreaterThan(image.size.width, 0)
    }

    func testPDFExportProducesFile() throws {
        let lib = LibraryViewModel()
        let notebook = lib.createNotebook(title: "PDF", context: context)
        let service = ExportService(storage: FileStorage())
        let url = service.temporaryFileURL(name: "test", ext: "pdf")
        try service.exportPDF(pages: notebook.orderedPages, notebook: notebook, to: url)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        let data = try Data(contentsOf: url)
        XCTAssertGreaterThan(data.count, 500)
        try? FileManager.default.removeItem(at: url)
    }

    func testPNGExportProducesFile() throws {
        let lib = LibraryViewModel()
        let notebook = lib.createNotebook(title: "PNG", context: context)
        let service = ExportService(storage: FileStorage())
        let page = notebook.orderedPages[0]
        let url = service.temporaryFileURL(name: "test", ext: "png")
        try service.exportImage(page: page, notebook: notebook, format: .png, to: url)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        try? FileManager.default.removeItem(at: url)
    }
}
