import SwiftUI
import PencilKit
import UIKit

/// UIViewRepresentable wrapper around PKCanvasView.
/// The canvas is configured once; drawing changes are debounced and persisted
/// by the parent through `onDrawingChange`.
struct CanvasRepresentable: UIViewRepresentable {
    let drawingData: Data?
    let tool: DrawingTool
    let style: ToolStyle
    let isEnabled: Bool
    let onDrawingChange: (PKDrawing) -> Void
    let registry: CanvasRegistry

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawingPolicy = .anyInput
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.delegate = context.coordinator
        canvas.tool = ToolFactory.tool(for: tool, style: style)
        canvas.drawing = drawingData.flatMap { try? PKDrawing(data: $0) } ?? PKDrawing()
        canvas.isScrollEnabled = true
        canvas.minimumZoomScale = 1
        canvas.maximumZoomScale = 4
        canvas.bouncesZoom = true
        context.coordinator.canvas = canvas
        DispatchQueue.main.async {
            registry.activeCanvas = canvas
        }
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {
        // Only swap the tool when the configuration actually changed to avoid
        // resetting the drawing or interrupting an in-progress stroke.
        let newTool = ToolFactory.tool(for: tool, style: style)
        if context.coordinator.lastToolSignature != toolSignature {
            canvas.tool = newTool
            context.coordinator.lastToolSignature = toolSignature
        }
        context.coordinator.onDrawingChange = onDrawingChange
        context.coordinator.isEnabled = isEnabled
        canvas.isUserInteractionEnabled = isEnabled
        registry.activeCanvas = canvas
    }

    private var toolSignature: String {
        "\(tool.rawValue)|\(style.inkColorHex)|\(style.width)|\(style.opacity)|\(style.inkTypeRaw)"
    }

    @MainActor
    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: CanvasRepresentable
        weak var canvas: PKCanvasView?
        var lastToolSignature: String = ""
        var onDrawingChange: ((PKDrawing) -> Void)?
        var isEnabled = true
        private var persistWork: DispatchWorkItem?

        init(parent: CanvasRepresentable) {
            self.parent = parent
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            // Debounce persistence so we don't archive the drawing on every
            // touch-move event.
            persistWork?.cancel()
            let work = DispatchWorkItem { [weak self, weak canvasView] in
                guard let self, let canvasView else { return }
                Task { @MainActor in
                    self.onDrawingChange?(canvasView.drawing)
                }
            }
            persistWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: work)
        }

        func canvasViewDidBeginUsingTool(_ canvasView: PKCanvasView) {
            // Flush any pending persist before a new tool interaction.
            persistWork?.perform()
            persistWork?.cancel()
        }
    }
}
