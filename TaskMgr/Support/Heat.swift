//
//  Heat.swift
//  TaskMgr
//
//  Resource columns use a blue base with four higher levels of activity.
//

import SwiftUI
import TaskMgrCore

enum Heat {
    private static let colors = [
        Color(light: 0xeff7ff, dark: 0x14263e),
        Color(light: 0xdcefff, dark: 0x0b3369),
        Color(light: 0xb8dffc, dark: 0x0b4586),
        Color(light: 0x91cdf8, dark: 0x08569e),
        Color(light: 0x66b6ef, dark: 0x0768b6)
    ]

    static func tier(_ value: Double, _ thresholds: [Double]) -> Int {
        HeatTier.tier(value, thresholds)
    }

    static func color(_ tier: Int) -> Color {
        colors[min(max(tier, 0), colors.count - 1)]
    }

    static let cpu = [0.5, 3.0, 8.0, 12.0]
    static let memoryMB = [500.0, 1_500, 3_000, 6_000]
    static let diskMBps = [0.05, 1, 10, 30]
    static let networkMbps = [0.1, 1, 5, 20]
    static let gpu = [0.5, 5, 20, 50]
    static let cpuSeconds = [1.0, 300, 1_800, 7_200]
    static let transferMB = [0.05, 100, 1_000, 10_000]
}

/// Only resource values receive a fill. The column headings inherit the page background.
struct ResourceCell: View {
    let text: String
    let width: CGFloat
    let tier: Int
    var dim = false
    var alignment: Alignment = .trailing

    var body: some View {
        Text(text)
            .monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.8)
            .foregroundStyle(dim ? Color.secondary : Color.primary)
            .padding(.horizontal, 8)
            .frame(width: width, height: 28, alignment: alignment)
            .background(Heat.color(tier))
            .overlay(alignment: .leading) { Color.primary.opacity(0.07).frame(width: 1) }
    }
}

private struct ResourceRowHighlight: ViewModifier {
    var selected: Bool
    @State private var hovering = false

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .overlay {
                Color.primary.opacity(selected ? 0.11 : hovering ? 0.055 : 0)
                    .allowsHitTesting(false)
            }
            .overlay(alignment: .leading) {
                if selected {
                    Capsule().fill(Color(light: 0x0067c0, dark: 0x60cdff)).frame(width: 3, height: 18)
                }
            }
            .onHover { hovering = $0 }
    }
}

extension View {
    func resourceRow(selected: Bool) -> some View {
        modifier(ResourceRowHighlight(selected: selected))
    }
}
