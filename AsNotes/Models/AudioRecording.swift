import Foundation
import SwiftData

/// An audio recording associated with a notebook (and optionally a page index).
@Model
final class AudioRecording {
    var id: UUID = UUID()
    var fileName: String = ""
    var duration: Double = 0
    var createdAt: Date = Date()
    var pageIndex: Int = -1

    @Relationship(inverse: \Notebook.recordings)
    var notebook: Notebook? = nil

    init(fileName: String, duration: Double, notebook: Notebook? = nil, pageIndex: Int = -1) {
        self.fileName = fileName
        self.duration = duration
        self.notebook = notebook
        self.pageIndex = pageIndex
    }
}
