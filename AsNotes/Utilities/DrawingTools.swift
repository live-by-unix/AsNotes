import Foundation
import SwiftUI
import PencilKit
import UIKit

/// Drawing tools exposed in the editor toolbar.
enum DrawingTool: String, CaseIterable, Identifiable {
    case pen
    case pencil
    case highlighter
    case fountainPen
    case eraser
    case lasso
    case text
    case shapes
    case image

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pen: return "Pen"
        case .pencil: return "Pencil"
        case .highlighter: return "Highlighter"
        case .fountainPen: return "Fountain Pen"
        case .eraser: return "Eraser"
        case .lasso: return "Lasso"
        case .text: return "Text"
        case .shapes: return "Shapes"
        case .image: return "Image"
        }
    }

    var systemImage: String {
        switch self {
        case .pen: return "pencil.tip"
        case .pencil: return "pencil.and.scribble"
        case .highlighter: return "highlighter"
        case .fountainPen: return "drop"
        case .eraser: return "eraser"
        case .lasso: return "lasso"
        case .text: return "textformat"
        case .shapes: return "square.on.circle"
        case .image: return "photo"
        }
    }

    /// Tools that map onto PencilKit canvas interaction.
    var isDrawingTool: Bool {
        switch self {
        case .pen, .pencil, .highlighter, .fountainPen, .eraser, .lasso: return true
        default: return false
        }
    }
}

/// User-configurable style for a drawing tool.
struct ToolStyle: Equatable {
    var inkColorHex: String
    var width: CGFloat
    var opacity: CGFloat
    /// 0 = default ink, 1 = fountain pen (only meaningful for pen-like tools).
    var inkTypeRaw: Int = 0

    static let `default` = ToolStyle(inkColorHex: "#1C1C1E", width: 3, opacity: 1)
}

/// Maps AsNotes drawing tools to PKTool configurations.
enum ToolFactory {
    static func tool(for tool: DrawingTool, style: ToolStyle) -> PKTool {
        switch tool {
        case .pen:
            let ink: PKInkingTool.InkType = style.inkTypeRaw == 1 ? .fountainPen : .pen
            return PKInkingTool(ink, color: UIColor(Color(hex: style.inkColorHex)), width: style.width)
        case .pencil:
            return PKInkingTool(.pencil, color: UIColor(Color(hex: style.inkColorHex)), width: style.width)
        case .highlighter:
            let base = UIColor(Color(hex: style.inkColorHex))
            return PKInkingTool(.marker, color: base.withAlphaComponent(0.35), width: max(style.width * 4, 16))
        case .fountainPen:
            return PKInkingTool(.fountainPen, color: UIColor(Color(hex: style.inkColorHex)), width: style.width)
        case .eraser:
            return PKEraserTool(.vector)
        case .lasso:
            return PKLassoTool()
        default:
            return PKInkingTool(.pen, color: UIColor(Color(hex: style.inkColorHex)), width: style.width)
        }
    }
}
