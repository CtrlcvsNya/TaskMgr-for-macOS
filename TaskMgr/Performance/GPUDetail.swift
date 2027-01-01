//
//  GPUDetail.swift
//  TaskMgr
//
//  Selectable engine charts and the accelerator's system memory counters.
//

import SwiftUI
import AppKit

struct GPUDetail: View {
    let store: PerformanceStore

    private enum Engine: String, CaseIterable {
        case utilization = "Utilization"
        case renderer = "Renderer"
        case tiler = "Tiler"

        var detail: String {
            switch self {
            case .utilization: PerformanceDevice.gpu.activityDescription
            case .renderer: tr("How busy the GPU is shading pixels and rendering images.")
            case .tiler: tr("How busy the GPU is sorting geometry into screen tiles for rendering.")
            }
        }
    }

    private var allocatedHelp: String { tr("System memory reserved by the GPU driver, including unused allocations.") }
    private var sharedHelp: String { tr("System memory the GPU is currently using.") }

    @State private var left: Engine = .renderer
    @State private var right: Engine = .tiler

    private var available: [Engine] {
        Engine.allCases.filter { reading($0) != nil }
    }

    var body: some View {
        PerformanceDetail(title: store.gpuTitle, subtitle: store.gpuName, stats: stats, facts: facts) {
            VStack(spacing: 10) {
                let engines = available
                if !engines.isEmpty {
                    let first = engines.contains(left) ? left : engines[0]
                    let second = engines.contains(right) && right != first ? right : engines.first { $0 != first }
                    HStack(spacing: 10) {
                        engineGraph(first, other: second, column: $left, opposite: $right)
                        if let second {
                            engineGraph(second, other: first, column: $right, opposite: $left)
                        }
                    }
                }
                if let bytes = store.gpuStats?.allocatedMemory {
                    memoryGraph(tr("Allocated GPU memory"), store.gpuAllocated, bytes: bytes, detail: allocatedHelp)
                }
                if let bytes = store.gpuStats?.memoryInUse {
                    memoryGraph(tr("Shared GPU memory usage"), store.gpuMemory, bytes: bytes, detail: sharedHelp)
                }
                if engines.isEmpty && store.gpuStats?.allocatedMemory == nil && store.gpuStats?.memoryInUse == nil {
                    ContentUnavailableView(tr("GPU activity unavailable"), systemImage: "chart.xyaxis.line")
                }
            }
        }
    }

    private func reading(_ engine: Engine) -> Double? {
        switch engine {
        case .utilization: store.gpuStats?.utilization
        case .renderer: store.gpuStats?.renderer
        case .tiler: store.gpuStats?.tiler
        }
    }

    private func history(_ engine: Engine) -> MetricHistory {
        switch engine {
        case .utilization: store.gpu
        case .renderer: store.gpuRenderer
        case .tiler: store.gpuTiler
        }
    }

    private func engineGraph(_ engine: Engine, other: Engine?, column: Binding<Engine>,
                             opposite: Binding<Engine>) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                if available.count > 1 {
                    Menu {
                        ForEach(available, id: \.self) { option in
                            Button(tr(option.rawValue)) {
                                if option == other { opposite.wrappedValue = engine }
                                column.wrappedValue = option
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.down").font(.system(size: 10))
                            Text(tr(engine.rawValue))
                        }
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()
                } else {
                    Text(tr(engine.rawValue))
                }
                Spacer(minLength: 0)
                Text(reading(engine).map(PerformanceFormat.percent) ?? "–")
                    .font(.system(size: 12)).foregroundStyle(PerformanceStyle.caption).monospacedDigit()
            }
            LiveGraph(series: [GraphSeries(values: history(engine).values, device: .gpu)], maxValue: 100)
                .frame(minHeight: 54)
        }
        .performanceTip(tr(engine.rawValue), value: reading(engine).map(PerformanceFormat.percent), detail: engine.detail)
    }

    private func memoryGraph(_ title: String, _ samples: MetricHistory, bytes: UInt64, detail: String) -> some View {
        let capacity = store.hardware.memoryBytes
        return GraphSection(title: title, maxLabel: PerformanceFormat.gigabytes(capacity),
                            maxValue: Double(capacity), series: [GraphSeries(values: samples.values, device: .gpu)],
                            minHeight: 42, showTime: false)
            .performanceTip(title, value: PerformanceFormat.memorySize(bytes), detail: detail)
    }

    private var stats: [[PerformanceStat]] {
        var first = [PerformanceStat(label: tr("Utilization"), value: store.gpuUtilization, detail: Engine.utilization.detail)]
        if let bytes = store.gpuStats?.allocatedMemory {
            first.append(PerformanceStat(label: tr("Allocated memory"), value: PerformanceFormat.gigabytes(bytes), detail: allocatedHelp))
        }
        var second: [PerformanceStat] = []
        if let used = store.gpuStats?.memoryInUse {
            second.append(PerformanceStat(label: tr("Shared GPU memory"),
                                          value: PerformanceFormat.usage(used, of: store.hardware.memoryBytes),
                                          detail: sharedHelp))
        }
        if let temperature = store.gpuTemperature {
            second.append(PerformanceStat(label: tr("Temperature"), value: temperature, detail: tr("GPU temperature reported by the hardware sensors.")))
        }
        return second.isEmpty ? [first] : [first, second]
    }

    private var facts: [PerformanceFact] {
        let info = store.gpuInfo
        var facts: [PerformanceFact] = []
        if let version = info.driverVersion { facts.append(PerformanceFact(label: tr("Driver version"), value: version)) }
        facts.append(PerformanceFact(label: tr("Metal support"), value: tr(info.metalSupport)))
        if let cores = info.coreCount { facts.append(PerformanceFact(label: tr("Cores"), value: "\(cores)")) }
        facts.append(PerformanceFact(label: tr("Memory type"), value: info.unifiedMemory ? tr("Unified") : tr("Dedicated")))
        if let display = NSScreen.main?.localizedName { facts.append(PerformanceFact(label: tr("Display"), value: display)) }
        return facts
    }
}
