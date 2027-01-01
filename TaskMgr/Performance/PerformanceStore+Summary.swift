//
//  PerformanceStore+Summary.swift
//  TaskMgr
//
//  Labels, hardware descriptions and live readings for the device list.
//

import Foundation
import TaskMgrCore

/// The content of one device card.
struct DeviceSummary {
    let name: String
    var model: String? = nil
    let subtitle: String
    let values: [Double]
    let maxValue: Double
}

extension PerformanceStore {

    func summary(for device: PerformanceDevice) -> DeviceSummary {
        switch device {
        case .cpu: cpuSummary
        case .memory: memorySummary
        case .disk(let id): diskSummary(id)
        case .network: networkSummary
        case .gpu: gpuSummary
        }
    }

    // MARK: Per device

    var cpuSpeed: String? {
        let hz = maximumCPUFrequencyHz == nil ? hardware.nominalFrequencyHz : cpuFrequencyHz
        return hz.map(PerformanceFormat.frequency)
    }

    private var cpuSummary: DeviceSummary {
        var subtitle = PerformanceFormat.percent(cpu.last ?? 0)
        if let cpuSpeed { subtitle += "  \(cpuSpeed)" }
        return DeviceSummary(name: "CPU", subtitle: subtitle, values: cpu.values, maxValue: 100)
    }

    private var memorySummary: DeviceSummary {
        let used = latest?.memory.used ?? 0
        let usage = PerformanceFormat.usage(used, of: hardware.usableMemoryBytes)
        let subtitle = "\(usage) (\(PerformanceFormat.percent(memory.last ?? 0)))"
        return DeviceSummary(name: tr("Memory"), subtitle: subtitle, values: memory.values, maxValue: 100)
    }

    private func diskSummary(_ id: String) -> DeviceSummary {
        let history = diskHistory[id] ?? DiskHistory()
        let disk = disks.first { $0.id == id }
        return DeviceSummary(name: disk.map(diskTitle) ?? id, model: disk.flatMap(diskType),
                             subtitle: PerformanceFormat.percent(history.active.last ?? 0),
                             values: history.active.values, maxValue: 100)
    }

    private var networkSummary: DeviceSummary {
        let combined = zip(netIn.values, netOut.values).map { $0 + $1 }
        let subtitle = ProcessFormat.networkSummary(sent: netOut.last ?? 0, received: netIn.last ?? 0,
                                                    sendLabel: tr("S:"), receiveLabel: tr("R:"))
        return DeviceSummary(name: network.map { tr($0.connectionType) } ?? tr("Network"),
                             model: network?.networkName ?? network?.interface, subtitle: subtitle, values: combined,
                             maxValue: PerformanceFormat.networkMax(combined.max() ?? 0))
    }

    private var gpuSummary: DeviceSummary {
        var subtitle = gpuUtilization
        if let gpuTemperature { subtitle += " (\(gpuTemperature))" }
        return DeviceSummary(name: gpuTitle, model: gpuName, subtitle: subtitle,
                             values: gpu.values, maxValue: 100)
    }

    // MARK: Titles

    var gpuName: String { gpuInfo.name == "Unknown GPU" ? tr("Unknown GPU") : gpuInfo.name }
    var gpuTitle: String { "GPU 0" }
    var gpuUtilization: String { gpuStats?.utilization.map(PerformanceFormat.percent) ?? "–" }
    var gpuTemperature: String? { gpuTemperatureCelsius.map { String(format: "%.0f °C", $0) } }

    func diskType(_ disk: PhysicalDisk) -> String? {
        if disk.isInternal && hardware.isAppleSilicon { return "SSD (NVMe)" }
        let kind = disk.isSolidState.map { $0 ? "SSD" : "HDD" }
        if let kind, let link = disk.interconnect { return "\(kind) (\(link))" }
        return kind ?? disk.interconnect
    }

    /// "Disk 0 (Macintosh HD)", "Disk 1 (Backup, Photos)". Disks are numbered in list order, internal first.
    func diskTitle(_ disk: PhysicalDisk) -> String {
        let number = disks.firstIndex { $0.id == disk.id } ?? 0
        let names = disk.volumes.prefix(2).map(\.name).joined(separator: ", ")
        return tr("Disk %@ (%@)", String(number), names.isEmpty ? disk.id : names)
    }

    /// "Wi-Fi (en0)", "Ethernet (en0)", or just "Network" with no adapter.
    var networkTitle: String {
        guard let network else { return tr("Network") }
        return "\(tr(network.connectionType)) (\(network.interface))"
    }
}
