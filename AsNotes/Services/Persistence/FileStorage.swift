import Foundation

/// Manages binary assets (images, PDFs, audio) outside the SwiftData store.
final class FileStorage {
    enum StorageError: LocalizedError {
        case directoryUnavailable
        case writeFailed(Error)
        case fileNotFound(String)

        var errorDescription: String? {
            switch self {
            case .directoryUnavailable: return "Storage directory is unavailable."
            case .writeFailed(let e): return "Failed to write file: \(e.localizedDescription)"
            case .fileNotFound(let name): return "File not found: \(name)"
            }
        }
    }

    let rootDirectory: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        rootDirectory = base.appendingPathComponent("AsNotesFiles", isDirectory: true)
        try? FileManager.default.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
    }

    /// Directory for a notebook's attachments.
    func notebookDirectory(_ notebookID: UUID) -> URL {
        let dir = rootDirectory.appendingPathComponent(notebookID.uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func save(_ data: Data, named name: String, in notebookID: UUID) throws -> String {
        let url = notebookDirectory(notebookID).appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            throw StorageError.writeFailed(error)
        }
        return name
    }

    func url(forFile name: String, in notebookID: UUID) -> URL {
        notebookDirectory(notebookID).appendingPathComponent(name)
    }

    func data(forFile name: String, in notebookID: UUID) throws -> Data {
        let url = url(forFile: name, in: notebookID)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw StorageError.fileNotFound(name)
        }
        return try Data(contentsOf: url)
    }

    func delete(_ name: String, in notebookID: UUID) {
        let url = url(forFile: name, in: notebookID)
        try? FileManager.default.removeItem(at: url)
    }

    func deleteNotebookFiles(_ notebookID: UUID) {
        let dir = rootDirectory.appendingPathComponent(notebookID.uuidString, isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
    }

    /// Total bytes used by attachments.
    func storageUsage() -> Int64 {
        var total: Int64 = 0
        let keys: [URLResourceKey] = [.fileSizeKey, .isRegularFileKey]
        if let enumerator = FileManager.default.enumerator(
            at: rootDirectory,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles]
        ) {
            for case let url as URL in enumerator {
                if let values = try? url.resourceValues(forKeys: Set(keys)),
                   values.isRegularFile == true {
                    total += Int64(values.fileSize ?? 0)
                }
            }
        }
        return total
    }

    static func uniqueFileName(prefix: String, ext: String) -> String {
        "\(prefix)_\(UUID().uuidString.prefix(8)).\(ext)"
    }
}
