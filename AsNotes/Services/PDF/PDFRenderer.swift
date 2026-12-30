import Foundation
import PDFKit
import UIKit
import PencilKit

/// Small rendering helpers for PDF pages.
enum PDFRenderer {
    /// Renders a PDFPage to a UIImage fitted to a target width (points).
    static func image(for page: PDFPage, targetWidth: CGFloat = 768, scale: CGFloat = 2) -> UIImage {
        let bounds = page.bounds(for: .mediaBox)
        let aspect = bounds.height / max(bounds.width, 1)
        let size = CGSize(width: targetWidth, height: targetWidth * aspect)
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            ctx.cgContext.saveGState()
            // Fit page bounds into target size.
            let sx = size.width / bounds.width
            let sy = size.height / bounds.height
            let s = min(sx, sy)
            ctx.cgContext.translateBy(x: -bounds.origin.x * s, y: -bounds.origin.y * s)
            ctx.cgContext.scaleBy(x: s, y: s)
            page.draw(with: .mediaBox, to: ctx.cgContext)
            ctx.cgContext.restoreGState()
        }
    }
}
