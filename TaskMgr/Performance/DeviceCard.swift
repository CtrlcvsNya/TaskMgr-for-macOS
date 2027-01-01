//
//  DeviceCard.swift
//  TaskMgr
//
//  One device in the Performance list, with its sparkline, model and current reading.
//

import SwiftUI

struct DeviceCard: View {
    let device: PerformanceDevice
    let summary: DeviceSummary
    let selected: Bool
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                LiveGraph(series: [GraphSeries(values: summary.values, device: device)],
                          maxValue: summary.maxValue, showGrid: false)
                    .frame(width: 60, height: summary.model == nil ? 40 : 48)

                VStack(alignment: .leading, spacing: 1) {
                    Text(summary.name)
                        .font(.system(size: 17))
                        .foregroundStyle(Color.primary)
                    if let model = summary.model {
                        Text(model)
                    }
                    Text(summary.subtitle)
                        .monospacedDigit()
                        .allowsTightening(true)
                        .minimumScaleFactor(device == .network ? 0.75 : 0.85)
                }
                .font(.system(size: 13))
                .foregroundStyle(PerformanceStyle.caption)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 10)
            .frame(height: summary.model == nil ? 62 : 68)
            .background(selected ? PerformanceStyle.selected : hovering ? Color.primary.opacity(0.045) : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .performanceTip([summary.name, summary.model].compactMap { $0 }.joined(separator: " · "),
                        detail: device.activityDescription)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
