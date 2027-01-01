//
//  CPUDetail.swift
//  TaskMgr
//
//  The CPU page: utilization graph (user + system), counts, uptime and core layout.
//

import SwiftUI

/// CPU detail panel.
struct CPUDetail: View {
    let store: PerformanceStore

    @Binding var perProcessor: Bool
    @Binding var showKernelTimes: Bool

    var body: some View {
        let hardware = store.hardware
        PerformanceDetail(title: "CPU", subtitle: hardware.processorName == "Processor" ? tr("Processor") : hardware.processorName, stats: stats, facts: facts,
                          readingsFraction: 0.46) {
            GraphFrame(title: showKernelTimes ? tr("% Utilization (system in red)") : tr("% Utilization"),
                       maxLabel: "100%", timeInTitle: perProcessor) {
                if perProcessor {
                    let histories = store.processors
                    let count = histories.isEmpty ? hardware.logicalCores : histories.count
                    CoreGrid(count: count, minimumCellHeight: 44) { index in
                        processorGraph(index, history: histories.isEmpty ? ProcessorHistory() : histories[index])
                    }
                } else {
                    LiveGraph(series: series(store.cpu, store.cpuSystem), maxValue: 100)
                        .frame(minHeight: 100)
                        .performanceTip("CPU", value: store.cpu.last.map(PerformanceFormat.percent),
                                        detail: PerformanceDevice.cpu.activityDescription)
                }
            }
            .contextMenu {
                Picker(tr("Change graph to"), selection: $perProcessor) {
                    Text(tr("Overall utilization")).tag(false)
                    Text(tr("Logical processors")).tag(true)
                }
                Toggle(tr("Show kernel times"), isOn: $showKernelTimes)
            }
        }
    }

    private func processorGraph(_ index: Int, history: ProcessorHistory) -> some View {
        let label = PerformanceFormat.processorLabel(index, type: store.hardware.coreTypes[index])
        let usage = history.total.last.map(PerformanceFormat.percent) ?? "–"
        return LiveGraph(series: series(history.total, history.system), maxValue: 100)
            .performanceTip(label, value: usage)
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityValue(usage)
    }

    private func series(_ total: MetricHistory, _ system: MetricHistory) -> [GraphSeries] {
        var lines = [GraphSeries(values: total.values, device: .cpu)]
        if showKernelTimes {
            lines.append(GraphSeries(values: system.values, device: .cpu,
                                     lineColor: Color(light: 0xc42b1c, dark: 0xff8178), dashed: true))
        }
        return lines
    }

    private var stats: [[PerformanceStat]] {
        var counts = [PerformanceStat(label: tr("Processes"), value: String(store.processCount)),
                      PerformanceStat(label: tr("Threads"), value: String(store.threadCount))]
        if let files = store.openFileCount {
            counts.append(PerformanceStat(label: tr("Open files"), value: String(files)))
        }
        var usage = [PerformanceStat(label: tr("Utilization"), value: PerformanceFormat.percent(store.cpu.last ?? 0))]
        var uptime = [PerformanceStat(label: tr("Up time"), value: PerformanceFormat.uptime(store.uptime))]
        if store.maximumCPUFrequencyHz != nil {
            usage.append(PerformanceStat(label: tr("Speed"), value: store.cpuSpeed ?? "–"))
            uptime.append(loadAverage)
        } else if let base = store.cpuSpeed {
            usage.append(PerformanceStat(label: tr("Base speed"), value: base))
        } else {
            usage.append(loadAverage)
        }
        return [usage, counts, uptime]
    }

    private var loadAverage: PerformanceStat {
        var load = [Double](repeating: 0, count: 3)
        let available = getloadavg(&load, 3) > 0
        return PerformanceStat(label: tr("Load average"), value: available ? String(format: "%.2f", load[0]) : "–")
    }

    private var facts: [PerformanceFact] {
        let hardware = store.hardware
        var result: [PerformanceFact] = []
        if let maximum = store.maximumCPUFrequencyHz {
            result.append(PerformanceFact(label: tr("Max speed"), value: PerformanceFormat.frequency(maximum)))
        }
        if let packages = hardware.packages {
            result.append(PerformanceFact(label: tr("Packages"), value: String(packages)))
        }
        result.append(PerformanceFact(label: tr("Cores"), value: hardware.coreSummary))
        result.append(PerformanceFact(label: tr("Logical processors"), value: String(hardware.logicalCores)))
        result.append(PerformanceFact(label: tr("Virtualization"), value: hardware.virtualizationSupported ? tr("Enabled") : tr("Not supported")))
        for (index, bytes) in [hardware.l1Cache, hardware.l2Cache, hardware.l3Cache].enumerated() {
            if let bytes, bytes > 0 {
                result.append(PerformanceFact(label: tr("L%@ cache", String(index + 1)), value: PerformanceFormat.cacheSize(bytes)))
            }
        }
        result.append(PerformanceFact(label: tr("Architecture"), value: tr(hardware.architecture)))
        result.append(PerformanceFact(label: tr("Thermal state"), value: PerformanceFormat.thermalState(ProcessInfo.processInfo.thermalState)))
        return result
    }
}
