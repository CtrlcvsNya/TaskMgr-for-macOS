//
//  PerformanceDetail.swift
//  TaskMgr
//
//  Device heading, charts, rows of live readings and a hardware information column.
//

import SwiftUI

struct PerformanceStat: Identifiable {
    let label: String
    let value: String
    var marker: Color?
    var dashed = false
    var detail: String?
    var id: String { label }
}

struct PerformanceFact: Identifiable {
    let label: String
    let value: String
    var id: String { label }
}

struct PerformanceDetail<Graphs: View>: View {
    let title: String
    let subtitle: String
    let stats: [[PerformanceStat]]
    let facts: [PerformanceFact]
    var readingsFraction: CGFloat = 0.54
    @ViewBuilder let graphs: () -> Graphs

    var body: some View {
        GeometryReader { area in
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline, spacing: 16) {
                        Text(title)
                            .font(.system(size: 32, weight: .regular))
                            .minimumScaleFactor(0.65)
                            .help(title)
                        Spacer(minLength: 0)
                        Text(subtitle)
                            .font(.system(size: 17))
                            .minimumScaleFactor(0.75)
                            .help(subtitle)
                    }
                    .lineLimit(1)

                    graphs()

                    HStack(alignment: .top, spacing: 16) {
                        readings
                            .frame(width: area.size.width * readingsFraction, alignment: .leading)
                        factList
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 12)
                }
                .frame(minHeight: area.size.height, idealHeight: area.size.height, alignment: .topLeading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    /// Preserve each device's grouping, even when its rows have different column counts.
    private var readings: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(stats.indices, id: \.self) { row in
                HStack(alignment: .top, spacing: 18) {
                    ForEach(stats[row]) { stat in
                        HStack(spacing: 8) {
                            if let color = stat.marker {
                                Path { path in
                                    path.move(to: CGPoint(x: 1, y: 0))
                                    path.addLine(to: CGPoint(x: 1, y: 40))
                                }
                                .stroke(color, style: StrokeStyle(lineWidth: 2, dash: stat.dashed ? [4, 2] : []))
                                .frame(width: 2, height: 40)
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text(stat.label).font(.system(size: 13)).foregroundStyle(PerformanceStyle.caption)
                                    .minimumScaleFactor(0.8)
                                Text(stat.value).font(.system(size: 23)).monospacedDigit()
                                    .minimumScaleFactor(0.65)
                            }
                            .lineLimit(1)
                        }
                        .performanceTip(stat.label, value: stat.value, detail: stat.detail)
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    private var factList: some View {
        Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 5) {
            ForEach(facts) { fact in
                GridRow(alignment: .firstTextBaseline) {
                    Text("\(fact.label):").foregroundStyle(PerformanceStyle.caption)
                        .lineLimit(1).minimumScaleFactor(0.85).layoutPriority(1)
                    Text(fact.value).textSelection(.enabled)
                        .lineLimit(2).minimumScaleFactor(0.85)
                        .help(fact.value)
                }
            }
        }
        .font(.system(size: 13))
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}
