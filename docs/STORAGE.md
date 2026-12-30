# Storage

## Layout

- **SwiftData store**: `Application Support/AsNotes.store` — `Folder`, `Notebook`, `Page`, `AudioRecording`.
- **Attachments**: `Application Support/AsNotesFiles/<NotebookUUID>/`
  - `img_*.png|jpg|heic` — inserted images
  - `pdf_*.pdf` — imported PDFs
  - `audio_*.m4a` — recordings

## Page payloads

| Field | Content |
|---|---|
| `drawingData` | `PKDrawing.dataRepresentation()` archive |
| `richTextData` | RTF `NSAttributedString` data |
| `imageFileNames` | filenames in the notebook attachment dir |
| `pdfFileName`/`pdfPageIndex` | source PDF reference for annotation pages |
| `ocrText` | cached Vision OCR output |
| `canvasData` | infinite-canvas JSON: tile map + viewport |

## Migration & integrity

- All writes use atomic `Data.write` for files and `context.save()` for metadata.
- `FileStorage` throws typed errors; UI surfaces `errorMessage` instead of silently dropping data.
- Deleting a notebook cascades pages/recordings and removes its attachment directory.
