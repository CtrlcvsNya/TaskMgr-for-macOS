//
//  MemoryDetail.swift
//  TaskMgr
//
//  Installed RAM, usable capacity, composition and live memory statistics.
//

import SwiftUI

struct MemoryDetail: View {
    let store: PerformanceStore

    private var total: UInt64 { store.hardware.usableMemoryBytes }
    private var memory: SystemStats.Memory { store.latest?.memory ?? SystemStats.Memory() }
    private var cacheHelp: String { tr("Recently used files that macOS can discard to free up RAM.") }
    private var tint: Color { PerformanceDevice.memory.tint }

    var body: some View {
        let type = store.memoryInfo?.type ?? (store.hardware.isAppleSilicon ? tr("Unified memory") : tr("Memory"))
        let capacity = PerformanceFormat.gigabytes(store.hardware.memoryBytes)
        PerformanceDetail(title: tr("Memory"), subtitle: "\(capacity) \(type)", stats: stats, facts: facts,
                          readingsFraction: 0.59) {
            VStack(alignment: .leading, spacing: 8) {
                GraphSection(title: tr("Memory usage"), maxLabel: PerformanceFormat.gigabytes(total),
                             maxValue: 100, series: [GraphSeries(values: store.memory.values, device: .memory)])
                    .performanceTip(tr("Memory usage"), value: PerformanceFormat.usage(memory.used, of: total),
                                    detail: PerformanceDevice.memory.activityDescription)
                composition
            }
        }
    }

    /// Compressed pages are a subset of used memory. Cached pages are reclaimable.
    private var composition: some View {
        let used = min(memory.used, total)
        let compressed = min(memory.compressed, used)
        let cached = min(memory.cached, total - used)
        return VStack(alignment: .leading, spacing: 4) {
            Text(tr("Memory composition")).font(.system(size: 12)).foregroundStyle(PerformanceStyle.caption)
            GeometryReader { area in
                let scale = area.size.width / CGFloat(max(total, 1))
                HStack(spacing: 0) {
                    segment(tr("In use"), detail: tr("RAM used by apps and macOS, excluding compressed memory."),
                            bytes: used - compressed, scale: scale, fill: 0.65)
                    segment(tr("Compressed"), detail: tr("Data macOS compresses to make room in RAM."),
                            bytes: compressed, scale: scale, fill: 0.9)
                    segment(tr("Cached"), detail: cacheHelp, bytes: cached, scale: scale, fill: 0.06)
                    Color.clear.contentShape(Rectangle())
                        .performanceTip(tr("Free"), value: PerformanceFormat.memorySize(total - used - cached),
                                        detail: tr("Unused RAM available immediately."))
                }
            }
            .frame(height: 50)
            .overlay(Rectangle().strokeBorder(tint, lineWidth: 1.5).allowsHitTesting(false))
        }
    }

    private func segment(_ name: String, detail: String, bytes: UInt64, scale: CGFloat, fill: Double) -> some View {
        PerformanceDevice.memory.fill.opacity(fill)
            .frame(width: CGFloat(bytes) * scale)
            .overlay(alignment: .trailing) { if bytes > 0 { tint.frame(width: 1) } }
            .performanceTip(name, value: PerformanceFormat.memorySize(bytes), detail: detail)
    }

    private var stats: [[PerformanceStat]] {
        let used = PerformanceFormat.gigabytes(memory.used)
        let compressed = PerformanceFormat.memorySize(memory.compressed)
        let swap = memory.swapTotal > 0 ? PerformanceFormat.usage(memory.swapUsed, of: memory.swapTotal) : "0 MB"
        return [
            [PerformanceStat(label: tr("In use (Compressed)"), value: "\(used) (\(compressed))",
                             detail: tr("Total RAM in use, with compressed memory in parentheses.")),
             PerformanceStat(label: tr("Available"), value: PerformanceFormat.gigabytes(total - min(total, memory.used)),
                             detail: tr("Free RAM plus cached memory that macOS can reclaim."))],
            [PerformanceStat(label: tr("Swap used"), value: swap, detail: tr("Disk space macOS uses to hold data moved out of RAM.")),
             PerformanceStat(label: tr("Cached"), value: PerformanceFormat.gigabytes(memory.cached),
                             detail: cacheHelp)],
            [PerformanceStat(label: tr("App memory"), value: PerformanceFormat.gigabytes(memory.app),
                             detail: tr("RAM currently used by applications.")),
             PerformanceStat(label: tr("Wired"), value: PerformanceFormat.gigabytes(memory.wired),
                             detail: tr("Memory that must stay in RAM and cannot be swapped out."))]
        ]
    }

    private var facts: [PerformanceFact] {
        var result: [PerformanceFact] = []
        if let speed = store.memoryInfo?.speed { result.append(PerformanceFact(label: tr("Speed"), value: speed)) }
        if let slots = store.memoryInfo?.slots { result.append(PerformanceFact(label: tr("Slots used"), value: tr("%@ of %@", String(slots.used), String(slots.total)))) }
        if let manufacturer = store.memoryInfo?.manufacturer {
            result.append(PerformanceFact(label: tr("Manufacturer"), value: manufacturer))
        }
        result.append(PerformanceFact(label: tr("Memory type"), value: store.hardware.isAppleSilicon ? tr("Unified") : "DRAM"))
        result.append(PerformanceFact(label: tr("Memory pressure"), value: tr(memory.pressure.rawValue.capitalized)))
        result.append(PerformanceFact(label: tr("Page size"), value: "\(store.hardware.pageSize / 1024) KB"))
        if total < store.hardware.memoryBytes {
            result.append(PerformanceFact(label: tr("System reserved"), value: PerformanceFormat.memorySize(store.hardware.memoryBytes - total)))
        }
        return result
    }
}
