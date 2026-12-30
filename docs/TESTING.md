# Testing

## Unit tests

`AsNotesTests` covers models, page management, drawing/rich-text serialization, search (titles + OCR text), file storage, export, and settings. They run against an in-memory SwiftData container.

```sh
xcodebuild test -project AsNotes.xcodeproj -scheme AsNotes   -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M4)'
```

## UI tests

`AsNotesUITests` launches the app and exercises library navigation and settings.

## Manual test checklist

- Create/rename/delete/duplicate notebooks and folders
- Draw with Pencil & finger; undo/redo; lasso; eraser
- Switch paper templates; add/duplicate/delete/reorder pages
- Type rich text on a page
- Import a PDF and annotate; export annotated PDF
- Record audio; playback with seek
- Export PNG/JPEG/PDF via share sheet
- Enable iCloud sync (requires signed build) and verify sync
