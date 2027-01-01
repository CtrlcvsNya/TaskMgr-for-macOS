//
//  GraphSection.swift
//  TaskMgr
//
//  Task Manager graph headings and axis labels.
//

import SwiftUI

struct GraphSection: View {
    let title: String
    let maxLabel: String
    let maxValue: Double
    let series: [GraphSeries]
    var minHeight: CGFloat = 70
    var showTime = true

    var body: some View {
        GraphFrame(title: title, maxLabel: maxLabel, showTime: showTime) {
            LiveGraph(series: series, maxValue: maxValue)
                .frame(maxWidth: .infinity, minHeight: minHeight, maxHeight: .infinity)
        }
    }
}

/// A single trace and a processor grid use the same scale and time labels.
struct GraphFrame<Plot: View>: View {
    let title: String
    let maxLabel: String
    var showTime = true
    var timeInTitle = false
    @ViewBuilder let plot: () -> Plot

    private var timeLabel: String {
        guard let interval = AppPrefs.shared.refresh.seconds else { return tr("Paused") }
        let seconds = Int(Double(MetricHistory.capacity) * interval)
        return seconds > 60 ? tr("%@ minutes", String(seconds / 60)) : tr("%@ seconds", String(seconds))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                if timeInTitle {
                    Text(AppPrefs.shared.refresh == .paused ? tr("%@ · Paused", title) : tr("%@ over %@", title, timeLabel))
                } else {
                    Text(title)
                }
                Spacer(minLength: 4)
                Text(maxLabel).monospacedDigit()
            }
            plot()
            if showTime && !timeInTitle {
                HStack {
                    Text(timeLabel)
                    Spacer()
                    Text("0")
                }
            }
        }
        .font(.system(size: 12))
        .foregroundStyle(PerformanceStyle.caption)
        .lineLimit(1)
    }
}
