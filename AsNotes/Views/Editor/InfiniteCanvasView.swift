import SwiftUI
import PencilKit
import UIKit

/// Persisted state for an infinite canvas: tiled drawings + viewport.
struct InfiniteCanvasState: Codable {
    /// tileKey ("x,y") -> base64-encoded PKDrawing data
    var tiles: [String: String] = [:]
    var centerX: Double = 0
    var centerY: Double = 0
    var zoom: Double = 1

    static let tileSize: CGFloat = 1024
    /// Grid spans -10...10 tiles in each axis → 21×21 tiles ≈ 21,504pt square.
    static let tileRange = -10...10

    static func tileKey(x: Int, y: Int) -> String { "\(x),\(y)" }
}

/// Infinite canvas: a tiled PKCanvasView surface inside a zoomable scroll view.
/// Tiles are created lazily for the visible region and persisted as PKDrawing
/// blobs, so memory usage stays bounded regardless of canvas extent.
struct InfiniteCanvasView: View {
    let notebook: Notebook
    @ObservedObject var viewModel: NotebookViewModel

    @Environment(\.modelContext) private var context
    @StateObject private var store = InfiniteCanvasStore()

    var body: some View {
        InfiniteCanvasRepresentable(
            state: store,
            tool: viewModel.currentTool,
            style: viewModel.style(for: viewModel.currentTool),
            onPersist: { data in
                guard let page = notebook.orderedPages.first else { return }
                page.canvasData = data
                page.modifiedAt = Date()
                try? context.save()
            }
        )
        .onAppear {
            store.load(from: notebook.orderedPages.first?.canvasData)
        }
        .onDisappear {
            store.flush()
        }
    }
}

/// Holds tile drawing data and coordinates persistence.
@MainActor
final class InfiniteCanvasStore: ObservableObject {
    @Published private(set) var tiles: [String: PKDrawing] = [:]
    private var viewport = InfiniteCanvasState()
    private var persistWork: DispatchWorkItem?
    private var onPersist: ((Data) -> Void)?

    func configure(persist: @escaping (Data) -> Void) {
        onPersist = persist
    }

    func load(from data: Data?) {
        guard let data,
              let decoded = try? JSONDecoder().decode(InfiniteCanvasState.self, from: data) else { return }
        viewport = decoded
        for (key, base64) in decoded.tiles {
            if let drawingData = Data(base64Encoded: base64),
               let drawing = try? PKDrawing(data: drawingData) {
                tiles[key] = drawing
            }
        }
    }

    func drawing(forTileX x: Int, y: Int) -> PKDrawing? {
        tiles[InfiniteCanvasState.tileKey(x: x, y: y)]
    }

    func setDrawing(_ drawing: PKDrawing, forTileX x: Int, y: Int) {
        tiles[InfiniteCanvasState.tileKey(x: x, y: y)] = drawing
        schedulePersist()
    }

    func updateViewport(centerX: Double, centerY: Double, zoom: Double) {
        viewport.centerX = centerX
        viewport.centerY = centerY
        viewport.zoom = zoom
        schedulePersist()
    }

    func viewportState() -> (x: Double, y: Double, zoom: Double) {
        (viewport.centerX, viewport.centerY, viewport.zoom)
    }

    func flush() {
        persistWork?.perform()
        persistWork?.cancel()
        persistNow()
    }

    private func schedulePersist() {
        persistWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in self?.persistNow() }
        }
        persistWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: work)
    }

    private func persistNow() {
        var state = viewport
        state.tiles = [:]
        for (key, drawing) in tiles {
            if let data = try? drawing.dataRepresentation() {
                state.tiles[key] = data.base64EncodedString()
            }
        }
        if let data = try? JSONEncoder().encode(state) {
            onPersist?(data)
        }
    }
}

// MARK: - UIKit implementation

struct InfiniteCanvasRepresentable: UIViewRepresentable {
    let state: InfiniteCanvasStore
    let tool: DrawingTool
    let style: ToolStyle
    let onPersist: (Data) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .systemBackground

        let scrollView = UIScrollView()
        scrollView.delegate = context.coordinator
        scrollView.minimumZoomScale = 0.25
        scrollView.maximumZoomScale = 4.0
        scrollView.bouncesZoom = true
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.backgroundColor = .systemBackground
        container.addSubview(scrollView)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: container.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        ])

        let contentSize: CGFloat = 20480
        let content = UIView(frame: CGRect(x: 0, y: 0, width: contentSize, height: contentSize))
        scrollView.addSubview(content)
        scrollView.contentSize = CGSize(width: contentSize, height: contentSize)
        context.coordinator.contentView = content
        context.coordinator.scrollView = scrollView
        context.coordinator.container = container

        state.configure { data in
            DispatchQueue.main.async { onPersist(data) }
        }
        DispatchQueue.main.async {
            context.coordinator.restoreViewport(in: scrollView, container: container)
        }
        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.updateTool(tool: tool, style: style)
        context.coordinator.reloadVisibleTiles()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIView, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions()
    }

    @MainActor
    final class Coordinator: NSObject, UIScrollViewDelegate {
        var parent: InfiniteCanvasRepresentable
        weak var scrollView: UIScrollView?
        weak var contentView: UIView?
        weak var container: UIView?
        private var tileViews: [String: PKCanvasView] = [:]
        private var currentTool = DrawingTool.pen
        private var currentStyle = ToolStyle.default
        private var lastToolSignature = ""

        init(parent: InfiniteCanvasRepresentable) {
            self.parent = parent
            self.currentTool = parent.tool
            self.currentStyle = parent.style
        }

        func updateTool(tool: DrawingTool, style: ToolStyle) {
            let signature = "\(tool.rawValue)|\(style.inkColorHex)|\(style.width)"
            currentTool = tool
            currentStyle = style
            if signature != lastToolSignature {
                lastToolSignature = signature
                let pkTool = ToolFactory.tool(for: tool, style: style)
                for canvas in tileViews.values { canvas.tool = pkTool }
            }
        }

        // MARK: Zoom

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { contentView }

        func scrollViewDidZoom(_ scrollView: UIScrollView) {
            persistViewport()
            reloadVisibleTiles()
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            reloadVisibleTiles()
            persistViewport()
        }

        private func persistViewport() {
            guard let scrollView, let contentView else { return }
            let visible = scrollView.bounds
            let center = CGPoint(
                x: visible.midX + scrollView.contentOffset.x,
                y: visible.midY + scrollView.contentOffset.y
            )
            let zoom = scrollView.zoomScale
            Task { @MainActor in
                parent.state.updateViewport(centerX: Double(center.x), centerY: Double(center.y), zoom: Double(zoom))
            }
        }

        // MARK: Tiles

        private static let tileSize = InfiniteCanvasState.tileSize
        private static let range = InfiniteCanvasState.tileRange
        private static let contentSize: CGFloat = 20480
        private static let origin: CGFloat = 10240 // center of content

        func reloadVisibleTiles() {
            guard let scrollView, let contentView else { return }
            let zoom = scrollView.zoomScale
            // Visible rect in content coordinates.
            let visibleRect = CGRect(
                x: scrollView.contentOffset.x / zoom,
                y: scrollView.contentOffset.y / zoom,
                width: scrollView.bounds.width / zoom,
                height: scrollView.bounds.height / zoom
            )
            let minTX = Int(floor((visibleRect.minX - Self.origin) / Self.tileSize)) - 1
            let maxTX = Int(floor((visibleRect.maxX - Self.origin) / Self.tileSize)) + 1
            let minTY = Int(floor((visibleRect.minY - Self.origin) / Self.tileSize)) - 1
            let maxTY = Int(floor((visibleRect.maxY - Self.origin) / Self.tileSize)) + 1

            var needed = Set<String>()
            for tx in minTX...maxTX {
                for ty in minTY...maxTY where Self.range.contains(tx) && Self.range.contains(ty) {
                    let key = InfiniteCanvasState.tileKey(x: tx, y: ty)
                    needed.insert(key)
                    if let existing = tileViews[key] {
                        // Refresh in case the store loaded after the tile was created.
                        if let drawing = parent.state.drawing(forTileX: tx, y: ty) {
                            existing.drawing = drawing
                        }
                    } else {
                        tileViews[key] = makeTile(x: tx, y: ty, in: contentView)
                    }
                }
            }
            // Drop tiles far outside the visible set to bound memory.
            for (key, view) in tileViews where !needed.contains(key) {
                view.removeFromSuperview()
                tileViews.removeValue(forKey: key)
            }
        }

        private func makeTile(x tx: Int, y ty: Int, in contentView: UIView) -> PKCanvasView {
            let key = InfiniteCanvasState.tileKey(x: tx, y: ty)
            let originX = Self.origin + CGFloat(tx) * Self.tileSize
            let originY = Self.origin + CGFloat(ty) * Self.tileSize
            let canvas = PKCanvasView(frame: CGRect(x: originX, y: originY, width: Self.tileSize, height: Self.tileSize))
            canvas.drawingPolicy = .anyInput
            canvas.backgroundColor = .clear
            canvas.isOpaque = false
            canvas.clipsToBounds = true
            canvas.delegate = TileDelegate(owner: self, tileX: tx, tileY: ty)
            canvas.tool = ToolFactory.tool(for: currentTool, style: currentStyle)
            if let drawing = parent.state.drawing(forTileX: tx, y: ty) {
                canvas.drawing = drawing
            }
            contentView.addSubview(canvas)
            return canvas
        }

        fileprivate func tileDrawingChanged(x: Int, y: Int, drawing: PKDrawing) {
            Task { @MainActor in
                parent.state.setDrawing(drawing, forTileX: x, y: y)
            }
        }

        fileprivate func restoreViewport(in scrollView: UIScrollView, container: UIView) {
            let (cx, cy, zoom) = parent.state.viewportState()
            // Center the saved viewport once layout is complete.
            DispatchQueue.main.async {
                let size = container.bounds.size
                guard size.width > 0, size.height > 0 else { return }
                scrollView.zoomScale = CGFloat(min(max(zoom, 0.25), 4.0))
                scrollView.contentOffset = CGPoint(
                    x: CGFloat(cx) * scrollView.zoomScale - size.width / 2,
                    y: CGFloat(cy) * scrollView.zoomScale - size.height / 2
                )
                scrollView.setZoomScale(scrollView.zoomScale, animated: false)
                self.reloadVisibleTiles()
            }
        }
    }

    /// Per-tile PKCanvasView delegate that reports drawing changes.
    final class TileDelegate: NSObject, PKCanvasViewDelegate {
        weak var owner: InfiniteCanvasRepresentable.Coordinator?
        let tileX: Int
        let tileY: Int
        private var work: DispatchWorkItem?

        init(owner: InfiniteCanvasRepresentable.Coordinator, tileX: Int, tileY: Int) {
            self.owner = owner
            self.tileX = tileX
            self.tileY = tileY
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            work?.cancel()
            let item = DispatchWorkItem { [weak self, weak canvasView] in
                guard let self, let canvasView else { return }
                Task { @MainActor in
                    self.owner?.tileDrawingChanged(x: self.tileX, y: self.tileY, drawing: canvasView.drawing)
                }
            }
            work = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: item)
        }
    }
}
