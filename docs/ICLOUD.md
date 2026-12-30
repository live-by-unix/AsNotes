# iCloud / CloudKit

## Configuration required (owner)

1. Apple Developer Program membership.
2. Create iCloud container `iCloud.com.livebyunix.AsNotes` in the developer portal.
3. Enable the **iCloud** capability on the `com.livebyunix.AsNotes` App ID with **CloudKit** service.
4. The entitlements file (`AsNotes/AsNotes.entitlements`) already declares the container; set your **Team ID** in Xcode Signing.

## How it works

- `AsDataModel.makeContainer(syncEnabled:)` switches the SwiftData `ModelConfiguration` between a CloudKit-backed private database and a purely local store.
- The toggle lives in Settings → iCloud Sync and persists via `SyncSettings`.
- `SyncManager` reports real `CKContainer.accountStatus` (available / noAccount / restricted / error). It never simulates sync.
- Because the store is created at launch, **changing the sync toggle requires an app relaunch** to take effect (documented limitation).

## Offline & conflicts

- SwiftData+CloudKit mirrors changes automatically; the app remains fully functional offline — changes queue and sync on reconnect.
- Last-writer-wins per record; drawings are atomic blobs so partial corruption is unlikely.
