# PDF Support

- Import via `UIDocumentPicker` (`.fileImporter`) → `PDFService.importPDF` validates with `PDFDocument` and stores bytes in the notebook attachment dir.
- Each imported PDF page becomes a `Page` with `pdfFileName` + `pdfPageIndex`; the page renders the PDF page image as its background and accepts PencilKit annotations on top.
- `PDFService.exportAnnotatedPDF` re-renders each source page and draws the stored `PKDrawing` overlay — no full-document rasterization.
- `ExportService.fullImage` composites PDF page + handwriting for PNG/JPEG export.
- Page cap: imports are limited to 50 pages per notebook import to bound memory.
