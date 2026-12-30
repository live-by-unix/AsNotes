import SwiftUI
import UIKit

/// Renders a paper template into a CGContext. Used both for the on-screen
/// page background (via UIViewRepresentable) and for exports/PDF generation.
enum PaperRenderer {
    /// Draws the template into the given rect of a graphics context.
    static func draw(template: PaperTemplate, in rect: CGRect, context: CGContext) {
        // Background
        UIColor(template.backgroundColor).setFill()
        context.fill(rect)

        guard template.id != PaperTemplate.blank.id else { return }

        context.saveGState()
        context.setStrokeColor(UIColor(template.lineColor).cgColor)
        context.setLineWidth(template.lineWidth)

        // Music staff lines (5 lines per staff).
        if template.id == "music" {
            let staffHeight = template.spacing * 4
            var y = rect.minY + template.margin
            while y + staffHeight <= rect.maxY {
                for i in 0..<5 {
                    let lineY = y + CGFloat(i) * (staffHeight / 4)
                    context.move(to: CGPoint(x: rect.minX + template.margin, y: lineY))
                    context.addLine(to: CGPoint(x: rect.maxX - template.margin, y: lineY))
                    context.strokePath()
                }
                y += staffHeight + template.spacing
            }
            context.restoreGState()
            return
        }

        let isGrid = template.id == "grid" || template.id == "graph" || template.id == "dotted"
        var y = rect.minY + template.margin
        while y <= rect.maxY {
            if isGrid {
                var x = rect.minX + template.margin
                while x <= rect.maxX {
                    context.move(to: CGPoint(x: x, y: rect.minY))
                    context.addLine(to: CGPoint(x: x, y: rect.maxY))
                    context.strokePath()
                    x += template.spacing
                }
            }
            if template.id == "dotted" {
                context.setFillColor(UIColor(template.lineColor).cgColor)
                var x = rect.minX + template.margin
                while x <= rect.maxX {
                    var yy = y
                    while yy <= rect.maxY {
                        context.fill(CGRect(x: x - 1, y: yy - 1, width: 2, height: 2))
                        yy += template.spacing
                    }
                    x += template.spacing
                }
            } else {
                context.move(to: CGPoint(x: rect.minX, y: y))
                context.addLine(to: CGPoint(x: rect.maxX, y: y))
                context.strokePath()
            }
            y += template.spacing
        }

        // Graph paper: heavier line every 5 cells.
        if template.id == "graph" {
            context.setLineWidth(template.lineWidth * 2)
            context.setStrokeColor(UIColor(template.lineColor).cgColor)
            var gy = rect.minY + template.margin
            var row = 0
            while gy <= rect.maxY {
                if row % 5 == 0 {
                    context.move(to: CGPoint(x: rect.minX, y: gy))
                    context.addLine(to: CGPoint(x: rect.maxX, y: gy))
                    context.strokePath()
                }
                row += 1
                gy += template.spacing
            }
            var gx = rect.minX + template.margin
            var col = 0
            while gx <= rect.maxX {
                if col % 5 == 0 {
                    context.move(to: CGPoint(x: gx, y: rect.minY))
                    context.addLine(to: CGPoint(x: gx, y: rect.maxY))
                    context.strokePath()
                }
                col += 1
                gx += template.spacing
            }
        }

        // Margin line for ruled / wide-ruled / cornell.
        if template.id == "ruled" || template.id == "wide-ruled" || template.id == "cornell" {
            context.setStrokeColor(UIColor(template.marginColor).cgColor)
            context.setLineWidth(1.4)
            context.move(to: CGPoint(x: template.margin - 24, y: rect.minY))
            context.addLine(to: CGPoint(x: template.margin - 24, y: rect.maxY))
            context.strokePath()
        }

        // Cornell summary column divider + bottom cue row.
        if template.id == "cornell" {
            context.setStrokeColor(UIColor(template.lineColor).cgColor)
            context.setLineWidth(1)
            let cueY = rect.maxY - 120
            context.move(to: CGPoint(x: rect.minX, y: cueY))
            context.addLine(to: CGPoint(x: rect.maxX, y: cueY))
            context.strokePath()
            let colX = rect.minX + template.margin + 90
            context.move(to: CGPoint(x: colX, y: rect.minY))
            context.addLine(to: CGPoint(x: colX, y: cueY))
            context.strokePath()
        }

        context.restoreGState()
    }

    /// Renders the template into a UIImage of the given size.
    static func image(template: PaperTemplate, size: CGSize, scale: CGFloat = 2) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            draw(template: template, in: CGRect(origin: .zero, size: size), context: ctx.cgContext)
        }
    }
}
