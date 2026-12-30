import Foundation
import SwiftData

/// A folder that can contain notebooks and other folders (nested organization).
@Model
final class Folder {
    var id: UUID = UUID()
    var name: String = ""
    var sortIndex: Int = 0
    var createdAt: Date = Date()
    var modifiedAt: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \Folder.parentFolder)
    var subfolders: [Folder]? = []

    @Relationship(deleteRule: .nullify, inverse: \Folder.subfolders)
    var parentFolder: Folder? = nil

    @Relationship(deleteRule: .nullify, inverse: \Notebook.folder)
    var notebooks: [Notebook]? = []

    init(name: String, parent: Folder? = nil) {
        self.name = name
        self.parentFolder = parent
    }
}
