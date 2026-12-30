import SwiftUI
import PencilKit

/// Container for all services used across the app.
final class AppDependencies: ObservableObject {
    let fileStorage: FileStorage
    let audioService: AudioService
    let ocrService: HandwritingOCRService
    let exportService: ExportService
    let syncManager: SyncManager
    let searchService: SearchService

    init() {
        let storage = FileStorage()
        self.fileStorage = storage
        self.audioService = AudioService(storage: storage)
        self.ocrService = HandwritingOCRService(storage: storage)
        self.exportService = ExportService(storage: storage)
        self.syncManager = SyncManager()
        self.searchService = SearchService(storage: storage)
    }
}
