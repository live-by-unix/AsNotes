# Features

Implemented in the current source tree:

- **Library**: folders (nested via parent relationships), favorites, recently-modified sort, name/date sorting, grid & list layouts, multi-select delete, context menus (rename, favorite, duplicate, move, delete), search.
- **Editor**: paginated pages with swipe navigation, page strip with add/duplicate/delete, Apple Pencil + finger input, pressure-aware PencilKit strokes, undo/redo, lasso, vector eraser, pen/pencil/highlighter/fountain-pen inks, custom color & width, text overlay (rich text), image insertion (Photos + Files), shape stamps (rectangle, ellipse, line, arrow, triangle), paper templates (blank, ruled, wide-ruled, college-ruled, grid, dotted, graph, music, Cornell), autosave.
- **Infinite canvas**: tiled PKCanvasView surface in a zoomable scroll view; tiles persist as PKDrawing blobs; viewport restored on reopen.
- **PDF**: import multi-page PDFs as annotatable pages; per-page drawing overlay; export annotated PDF.
- **Audio**: record/pause/resume/stop per notebook, playback with progress, interruption handling, AAC .m4a storage.
- **OCR**: Vision-based on-device text recognition stored per page; searchable.
- **Export**: whole-notebook PDF, per-page PNG/JPEG, share sheet.
- **Settings**: theme, default tool/color/width/template, autosave interval, iCloud toggle, storage usage, export scale, reset.
- **Sync**: SwiftData+CloudKit private database, opt-in, real `CKContainer.accountStatus` reporting.
