import Foundation
import SwiftUI

/// A paper template that can be rendered behind page content and in exports.
struct PaperTemplate: Identifiable, Hashable {
    let id: String
    let name: String
    let backgroundColor: Color
    let lineColor: Color
    let marginColor: Color
    /// Points between lines/grid cells.
    var spacing: CGFloat = 28
    /// Left/top margin in points.
    var margin: CGFloat = 56
    var lineWidth: CGFloat = 1

    static let blank = PaperTemplate(
        id: "blank", name: "Blank",
        backgroundColor: .white, lineColor: .clear, marginColor: .clear
    )
    static let ruled = PaperTemplate(
        id: "ruled", name: "Ruled",
        backgroundColor: .white,
        lineColor: Color(red: 0.75, green: 0.83, blue: 0.93),
        marginColor: Color(red: 0.93, green: 0.45, blue: 0.45),
        spacing: 28, margin: 60, lineWidth: 0.8
    )
    static let wideRuled = PaperTemplate(
        id: "wide-ruled", name: "Wide Ruled",
        backgroundColor: .white,
        lineColor: Color(red: 0.78, green: 0.86, blue: 0.95),
        marginColor: Color(red: 0.93, green: 0.45, blue: 0.45),
        spacing: 36, margin: 56, lineWidth: 0.8
    )
    static let collegeRuled = PaperTemplate(
        id: "college-ruled", name: "College Ruled",
        backgroundColor: .white,
        lineColor: Color(red: 0.80, green: 0.87, blue: 0.94),
        marginColor: .clear,
        spacing: 24, margin: 56, lineWidth: 0.6
    )
    static let grid = PaperTemplate(
        id: "grid", name: "Grid",
        backgroundColor: .white,
        lineColor: Color(red: 0.82, green: 0.86, blue: 0.92),
        marginColor: .clear,
        spacing: 20, margin: 40, lineWidth: 0.6
    )
    static let dotted = PaperTemplate(
        id: "dotted", name: "Dotted",
        backgroundColor: .white,
        lineColor: Color(red: 0.75, green: 0.80, blue: 0.88),
        marginColor: .clear,
        spacing: 24, margin: 48, lineWidth: 2
    )
    static let graph = PaperTemplate(
        id: "graph", name: "Graph",
        backgroundColor: .white,
        lineColor: Color(red: 0.80, green: 0.86, blue: 0.94),
        marginColor: Color(red: 0.85, green: 0.55, blue: 0.55),
        spacing: 20, margin: 40, lineWidth: 0.6
    )
    static let music = PaperTemplate(
        id: "music", name: "Music",
        backgroundColor: .white,
        lineColor: Color(red: 0.35, green: 0.35, blue: 0.38),
        marginColor: .clear,
        spacing: 32, margin: 48, lineWidth: 1.2
    )
    static let cornell = PaperTemplate(
        id: "cornell", name: "Cornell",
        backgroundColor: .white,
        lineColor: Color(red: 0.78, green: 0.84, blue: 0.92),
        marginColor: Color(red: 0.93, green: 0.45, blue: 0.45),
        spacing: 30, margin: 64, lineWidth: 0.8
    )

    static let all: [PaperTemplate] = [
        blank, ruled, wideRuled, collegeRuled, grid, dotted, graph, music, cornell,
    ]

    static func template(id: String) -> PaperTemplate {
        all.first { $0.id == id } ?? blank
    }
}
