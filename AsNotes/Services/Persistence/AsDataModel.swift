import Foundation
import SwiftData
import CloudKit

enum AsDataModel {
    static let schema = Schema([
        Folder.self,
        Notebook.self,
        Page.self,
        AudioRecording.self,
    ])

    static let storeURL: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("AsNotes.store")
    }()

    /// Builds the SwiftData container.
    ///
    /// CloudKit sync is enabled only when the user has turned it on in Settings
    /// (see `SyncManager`). When enabled we use a private CloudKit database so the
    /// app remains fully functional offline and without an iCloud account.
    static func makeContainer(syncEnabled: Bool = SyncSettings.iCloudSyncEnabled) -> ModelContainer {
        let config: ModelConfiguration
        if syncEnabled {
            config = ModelConfiguration(
                "AsNotes",
                schema: schema,
                url: storeURL,
                cloudKitDatabase: .private("iCloud.com.livebyunix.AsNotes")
            )
        } else {
            config = ModelConfiguration(
                "AsNotes",
                schema: schema,
                url: storeURL
            )
        }
        do {
            return try ModelContainer(for: schema, configurations: config)
        } catch {
            // Fall back to a local-only store if CloudKit configuration fails
            // (e.g. missing entitlement during development).
            let local = ModelConfiguration("AsNotes", schema: schema, url: storeURL)
            do {
                return try ModelContainer(for: schema, configurations: local)
            } catch {
                fatalError("Failed to create SwiftData container: \(error)")
            }
        }
    }
}
