import Foundation
import CloudKit
import Combine

/// Reflects the state of iCloud/CloudKit synchronization.
enum SyncStatus: Equatable {
    case disabled
    case checking
    case available
    case noAccount
    case restricted
    case couldNotDetermine
    case failed(String)

    var displayText: String {
        switch self {
        case .disabled: return "iCloud sync is off"
        case .checking: return "Checking iCloud…"
        case .available: return "iCloud sync is on"
        case .noAccount: return "No iCloud account"
        case .restricted: return "iCloud restricted"
        case .couldNotDetermine: return "iCloud status unknown"
        case .failed(let msg): return "Sync issue: \(msg)"
        }
    }
}

/// Manages CloudKit account status and the enable/disable toggle for sync.
///
/// Actual data synchronization is performed by SwiftData's CloudKit integration
/// (see `AsDataModel.makeContainer`). This manager surfaces account status,
/// triggers a container refresh, and persists the user's preference. It does not
/// fabricate sync state — status reflects real CKContainer account queries.
@MainActor
final class SyncManager: ObservableObject {
    @Published private(set) var status: SyncStatus = .disabled
    @Published var syncEnabled: Bool {
        didSet { SyncSettings.iCloudSyncEnabled = syncEnabled; refresh() }
    }

    private let containerID = "iCloud.com.livebyunix.AsNotes"

    init() {
        self.syncEnabled = SyncSettings.iCloudSyncEnabled
        refresh()
    }

    func refresh() {
        guard syncEnabled else {
            status = .disabled
            return
        }
        status = .checking
        let container = CKContainer(identifier: containerID)
        container.accountStatus { [weak self] accountStatus, error in
            Task { @MainActor in
                guard let self else { return }
                if let error {
                    self.status = .failed(error.localizedDescription)
                    return
                }
                switch accountStatus {
                case .available: self.status = .available
                case .noAccount: self.status = .noAccount
                case .restricted: self.status = .restricted
                case .couldNotDetermine: self.status = .couldNotDetermine
                @unknown default: self.status = .couldNotDetermine
                }
            }
        }
    }
}
