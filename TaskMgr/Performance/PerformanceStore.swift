//
//  PerformanceStore.swift
//  TaskMgr
//
//  Live machine-wide readings and their 60-sample history, for the Performance page.
//

import SwiftUI
import TaskMgrCore

/// Owns the Performance page's data.
///
/// The store lives at the window's root so graphs keep collecting samples while other pages are open.
@Observable
final class PerformanceStore {

    // MARK: History (oldest first, 60 readings)

    var cpu = MetricHistory()            // total %
    var cpuSystem = MetricHistory()      // system share, %
    private(set) var processors: [ProcessorHistory] = []
    var memory = MetricHistory()         // % of RAM in use
    /// Per-disk history, by BSD name ("disk0").
    var diskHistory: [String: DiskHistory] = [:]
    var netIn = MetricHistory()          // bytes per second
    var netOut = MetricHistory()
    var gpu = MetricHistory()            // %
    var gpuRenderer = MetricHistory()
    var gpuTiler = MetricHistory()
    var gpuMemory = MetricHistory()      // bytes of system memory in use by the GPU
    var gpuAllocated = MetricHistory()   // bytes allocated by the accelerator

    // MARK: Latest readings

    var latest: SystemStats.Snapshot?
    private(set) var cpuFrequencyHz: Int?
    var maximumCPUFrequencyHz: Int? { frequencySampler?.maximumHz }
    var gpuStats: GPUDeviceStats?
    private(set) var gpuTemperatureCelsius: Double?
    var processCount = 0
    var threadCount = 0
    var openFileCount: Int?
    var uptime: TimeInterval = 0

    // MARK: Slow-changing facts

    var network: NetworkInfo?
    var memoryInfo: MemoryInfo?
    /// Physical disks and their volumes; refreshed every few seconds so plugging a drive in shows up.
    var disks = PhysicalDisks.list()
    /// `nil` until `fdesetup` answers (or if it can't be read).
    var fileVault: Bool?

    let hardware = HardwareInfo.current
    let gpuInfo = GPUInfo.current

    /// Everything the device list shows, in order. Each physical disk gets its own entry.
    var devices: [PerformanceDevice] {
        [.cpu, .memory] + disks.map { .disk($0.id) } + [.network, .gpu]
    }

    private let stats = SystemStats()
    private var processorSampler = ProcessorSampler()
    private let frequencySampler = CPUFrequencySampler()
    private let gpuTemperatureSampler = GPUTemperatureSampler()

    // MARK: Loop

    /// Samples at the selected refresh interval until cancelled.
    func run() async {
        network = NetworkInfo.read()
        Task { memoryInfo = await Task.detached(priority: .utility) { MemoryInfo.read() }.value }
        Task { fileVault = await Task.detached { FileVault.isEnabled() }.value }

        var tick = 0
        while !Task.isCancelled {
            guard let interval = AppPrefs.shared.refresh.seconds else {
                if tick > 0 {
                    await frequencySampler?.reset()
                    tick = 0
                }
                try? await Task.sleep(for: .milliseconds(500))
                continue
            }
            await sample()
            if tick % 5 == 4 {   // addresses, signal and free space change slowly
                network = NetworkInfo.read()
                disks = await Task.detached { PhysicalDisks.list() }.value
                let present = Set(disks.map(\.id))
                diskHistory = diskHistory.filter { present.contains($0.key) }   // forget unplugged disks
            }
            tick += 1
            try? await Task.sleep(for: .seconds(interval))
        }
    }

    private func sample() async {
        if hardware.isAppleSilicon && gpuInfo.unifiedMemory {
            gpuTemperatureCelsius = await gpuTemperatureSampler.sample()
        }
        cpuFrequencyHz = await frequencySampler?.sample()
        let loads = processorSampler.sample()
        if let loads {
            if processors.count != loads.count {
                processors = Array(repeating: ProcessorHistory(), count: loads.count)
            }
            for (index, load) in loads.enumerated() {
                processors[index].total.append(load.utilization)
                processors[index].system.append(load.system)
            }
        } else {
            processors = []
        }

        if let s = stats.sample() {
            latest = s
            // Keep the summary and grid on the same sampling interval. The host-wide
            // counters can be cached across multiple reads at high refresh speeds.
            if let loads, !loads.isEmpty {
                cpu.append(loads.reduce(0) { $0 + $1.utilization } / Double(loads.count))
                cpuSystem.append(loads.reduce(0) { $0 + $1.system } / Double(loads.count))
            } else {
                cpu.append(s.cpu)
                cpuSystem.append(s.cpuSystem)
            }
            memory.append(s.memPct)
            for (id, sample) in s.disks { diskHistory[id, default: DiskHistory()].append(sample) }
            netIn.append(s.netIn)
            netOut.append(s.netOut)
        }

        gpuStats = GPUDeviceStats.read()
        if let g = gpuStats {
            if let utilization = g.utilization { gpu.append(utilization) }
            if let renderer = g.renderer { gpuRenderer.append(renderer) }
            if let tiler = g.tiler { gpuTiler.append(tiler) }
            if let used = g.memoryInUse {
                gpuMemory.append(Double(used))
            }
            if let allocated = g.allocatedMemory { gpuAllocated.append(Double(allocated)) }
        }

        let counts = ProcessCounts.read()
        processCount = counts.processes
        threadCount = counts.threads
        openFileCount = Sysctl.int("kern.num_files")
        uptime = Sysctl.uptime() ?? uptime
    }
}
