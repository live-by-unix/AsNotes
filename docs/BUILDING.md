# Building

## Simulator build (no signing needed)

```sh
xcodebuild -project AsNotes.xcodeproj -scheme AsNotes   -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M4)'   CODE_SIGNING_ALLOWED=NO build
```

## Device build

Requires an Apple Development team. In Xcode: target **AsNotes** → Signing & Capabilities → select your team. The iCloud capability requires the container `iCloud.com.livebyunix.AsNotes` to exist in your developer account (see ICLOUD.md).

## Archive / release

```sh
xcodebuild -project AsNotes.xcodeproj -scheme AsNotes -configuration Release   -archivePath build/AsNotes.xcarchive archive
```

Distribute via App Store Connect or Ad Hoc/Enterprise signing as appropriate.
