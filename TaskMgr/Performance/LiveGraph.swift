//
//  LiveGraph.swift
//  TaskMgr
//
//  Scrolling area graphs for the device list and detail view.
//

import SwiftUI

struct GraphSeries {
    let values: [Double]
    let device: PerformanceDevice
    var lineColor: Color?
    var dashed = false
}

/// New samples enter at the right edge. A secondary trace can share the same scale.
struct LiveGraph: View {
    let series: [GraphSeries]
    let maxValue: Double
    var showGrid = true

    var body: some View {
        Canvas { context, size in
            if showGrid { drawGrid(in: context, size: size) }
            for item in series { draw(item, in: context, size: size) }
        }
        .background(showGrid ? PerformanceStyle.background : PerformanceStyle.thumbnail)
        .overlay(Rectangle().strokeBorder(PerformanceStyle.border, lineWidth: 1))
        .clipped()
    }

    /// Wider columns and shallower rows match the time grid in Task Manager.
    private func drawGrid(in context: GraphicsContext, size: CGSize) {
        let columns = max(4, Int((size.width / 34).rounded()))
        let rows = max(4, Int((size.height / 15).rounded()))
        var grid = Path()
        for column in 1..<columns {
            let x = (size.width * CGFloat(column) / CGFloat(columns)).rounded(.down) + 0.5
            grid.move(to: CGPoint(x: x, y: 0))
            grid.addLine(to: CGPoint(x: x, y: size.height))
        }
        for row in 1..<rows {
            let y = (size.height * CGFloat(row) / CGFloat(rows)).rounded(.down) + 0.5
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: size.width, y: y))
        }
        context.stroke(grid, with: .color(PerformanceStyle.grid), lineWidth: 1)
    }

    private func draw(_ item: GraphSeries, in context: GraphicsContext, size: CGSize) {
        guard maxValue > 0, item.values.count > 1 else { return }
        let step = size.width / CGFloat(MetricHistory.capacity - 1)
        let start = size.width - CGFloat(item.values.count - 1) * step
        var line = Path()
        for (index, value) in item.values.enumerated() {
            let point = CGPoint(x: start + CGFloat(index) * step,
                                y: size.height * (1 - min(max(value / maxValue, 0), 1)))
            if index == 0 { line.move(to: point) } else { line.addLine(to: point) }
        }
        if !item.dashed {
            var area = line
            area.addLine(to: CGPoint(x: size.width, y: size.height))
            area.addLine(to: CGPoint(x: start, y: size.height))
            area.closeSubpath()
            context.fill(area, with: .color(item.device.fill.opacity(0.65)))
        }
        context.stroke(line, with: .color(item.lineColor ?? item.device.tint),
                       style: StrokeStyle(lineWidth: 1, lineJoin: .round, dash: item.dashed ? [4, 2] : []))
    }
}
