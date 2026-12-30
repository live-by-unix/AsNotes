# Architecture

AsNotes is a native iPadOS app (SwiftUI + PencilKit + SwiftData) generated with XcodeGen (`project.yml`).

## Layers

- **App/** — `AsNotesApp` entry point, `AppDependencies` service container.
- **Models/** — SwiftData `@Model` types: `Folder`, `Notebook`, `Page`, `AudioRecording`.
- **ViewModels/** — `LibraryViewModel` (folders/notebooks/sorting/selection), `NotebookViewModel` (tools, pages, autosave).
- **Views/** — `Library/`, `Editor/`, `Settings/`, `Components/`.
- **Services/** — `Persistence` (SwiftData container, `FileStorage`, `SearchService`), `Drawing` (tool mapping), `PDF` (import/render/export), `Audio` (record/playback), `OCR` (Vision), `Export` (PDF/PNG/JPEG), `CloudSync` (CloudKit status).
- **Utilities/** — settings, paper templates, paper renderer, shape renderer, formatting.

## Data flow

- Metadata lives in SwiftData (`AsNotes.store` in Application Support).
- Large binaries (images, PDFs, audio) live in `Application Support/AsNotesFiles/<notebookID>/` and are referenced by filename.
- `PKDrawing` archives are stored as `Data` on `Page.drawingData`; rich text as RTF `Data` on `richTextData`; infinite-canvas tiles as JSON on `canvasData`.
- Autosave: `PKCanvasView` drawing changes are debounced (~0.8s) then archived; `NotebookViewModel` saves the `ModelContext` on a timer.

## Editor

- Paginated notebooks: `TabView(.page)` of `CanvasPageView`s (paper background + `PKCanvasView` + text/image overlays).
- Infinite canvas: tiled `PKCanvasView`s inside a zoomable `UIScrollView`; only visible tiles are instantiated.
- Undo/redo routed through `PKCanvasView.undoManager` via `CanvasRegistry`.
