# PencilKit Integration

- `CanvasRepresentable` wraps `PKCanvasView` (`drawingPolicy = .anyInput`, zoom enabled).
- Tool mapping lives in `ToolFactory` (`Utilities/DrawingTools.swift`):
  - Pen → `PKInkingTool(.pen)` or `.fountainPen`
  - Pencil → `.pencil`
  - Highlighter → `.marker` at ~35% alpha, 4× width
  - Eraser → `PKEraserTool(.vector)`
  - Lasso → `PKLassoTool()`
- Drawing changes are debounced 0.8s then archived via `PKDrawing.dataRepresentation()`.
- The canvas is never recreated on SwiftUI updates — only `tool` is swapped when the tool signature changes.
- Double-tap Apple Pencil behavior is handled by PencilKit/system defaults.
- Infinite canvas uses one `PKCanvasView` per 1024pt tile inside a `UIScrollView`; only visible tiles exist at once.
