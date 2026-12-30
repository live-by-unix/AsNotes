import Foundation
import PencilKit
import UIKit

/// Shape kinds that can be stamped onto a page as PencilKit strokes.
enum ShapeKind: String, CaseIterable, Identifiable {
    case rectangle, ellipse, line, arrow, triangle

    var id: String { rawValue }
    var title: String {
        switch self {
        case .rectangle: return "Rectangle"
        case .ellipse: return "Ellipse"
        case .line: return "Line"
        case .arrow: return "Arrow"
        case .triangle: return "Triangle"
        }
    }
}

/// Generates PKDrawing shapes by approximating outlines with stroke points.
enum ShapeRenderer {
    /// Creates a PKDrawing of the shape inscribed in `rect`.
    static func drawing(for kind: ShapeKind, in rect: CGRect, style: ToolStyle) -> PKDrawing? {
        let points = samplePoints(for: kind, in: rect)
        guard points.count >= 2 else { return nil }
        let color = UIColor(Color(hex: style.inkColorHex))
        var strokePoints: [PKStrokePoint] = []
        let duration = 0.5
        for (i, point) in points.enumerated() {
            let time = duration * Double(i) / Double(max(points.count - 1, 1))
            strokePoints.append(PKStrokePoint(
                location: point,
                timeOffset: time,
                size: CGSize(width: style.width, height: style.width),
                opacity: Float(style.opacity),
                force: 1.0,
                azimuth: 0,
                altitude: .pi / 2
            ))
        }
        guard let path = PKStrokePath(controlPoints: strokePoints, creationDate: Date()) else { return nil }
        let ink = PKInk(.pen, color: color)
        let stroke = PKStroke(ink: ink, path: path)
        return PKDrawing(strokes: [stroke])
    }

    private static func samplePoints(for kind: ShapeKind, in rect: CGRect) -> [CGPoint] {
        var points: [CGPoint] = []
        let steps = 64
        switch kind {
        case .rectangle, .triangle:
            let vertices: [CGPoint]
            switch kind {
            case .rectangle:
                vertices = [
                    CGPoint(x: rect.minX, y: rect.minY),
                    CGPoint(x: rect.maxX, y: rect.minY),
                    CGPoint(x: rect.maxX, y: rect.maxY),
                    CGPoint(x: rect.minX, y: rect.maxY),
                ]
            case .triangle:
                vertices = [
                    CGPoint(x: rect.midX, y: rect.minY),
                    CGPoint(x: rect.maxX, y: rect.maxY),
                    CGPoint(x: rect.minX, y: rect.maxY),
                ]
            default:
                vertices = []
            }
            for i in 0..<vertices.count {
                let a = vertices[i]
                let b = vertices[(i + 1) % vertices.count]
                for s in 0..<steps {
                    let t = CGFloat(s) / CGFloat(steps)
                    points.append(CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
                }
            }
        case .ellipse:
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps) * .pi * 2
                points.append(CGPoint(
                    x: rect.midX + rect.width / 2 * cos(t),
                    y: rect.midY + rect.height / 2 * sin(t)
                ))
            }
        case .line:
            points = stride(from: 0, through: steps, by: 1).map { i in
                let t = CGFloat(i) / CGFloat(steps)
                return CGPoint(x: rect.minX + rect.width * t, y: rect.minY + rect.height * t)
            }
        case .arrow:
            // Shaft then arrowhead.
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps)
                points.append(CGPoint(x: rect.minX + rect.width * t, y: rect.midY))
            }
            let head: [CGPoint] = [
                CGPoint(x: rect.maxX, y: rect.midY),
                CGPoint(x: rect.maxX - 18, y: rect.midY - 10),
                CGPoint(x: rect.maxX - 18, y: rect.midY + 10),
                CGPoint(x: rect.maxX, y: rect.midY),
            ]
            points.append(contentsOf: head)
        }
        return points
    }
}
