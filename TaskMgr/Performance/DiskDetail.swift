//
//  DiskDetail.swift
//  TaskMgr
//
//  The Disk page for one physical disk: active-time and transfer-rate graphs, latency, and the disk's facts.
//

import SwiftUI

/// Disk detail panel. Shown once per physical disk (internal SSD, each external drive).
struct DiskDetail: View {
    let store: PerformanceStore
    /// BSD name of the disk to show, e.g. "disk0".
    let diskID: String

    var body: some View {
        if let disk = store.disks.first(where: { $0.id == diskID }) {
            content(for: disk)
        }
    }

    private func content(for disk: PhysicalDisk) -> some View {
        let history = store.diskHistory[disk.id] ?? DiskHistory()
        let transferMax = PerformanceFormat.niceMax(max(history.read.peak, history.write.peak), floor: 1_000_000)
        return PerformanceDetail(title: store.diskTitle(disk), subtitle: disk.model ?? (disk.isInternal ? "Internal disk" : "External disk"),
                                 stats: stats(history.latest), facts: facts(for: disk)) {
            VStack(spacing: 10) {
                GraphSection(title: "Active time", maxLabel: "100%", maxValue: 100,
                             series: [GraphSeries(values: history.active.values, device: .disk(diskID))], minHeight: 95)
                    .performanceTip("Active time", value: history.active.last.map(PerformanceFormat.percent),
                                    detail: PerformanceDevice.disk(diskID).activityDescription)
                GraphSection(title: "Disk transfer rate",
                             maxLabel: PerformanceFormat.rate(transferMax), maxValue: transferMax,
                             series: [GraphSeries(values: history.read.values, device: .disk(diskID)),
                                      GraphSeries(values: history.write.values, device: .disk(diskID), dashed: true)])
                    .frame(maxHeight: 145)
                    .performanceTip("Disk transfer rate", detail: "The solid line shows read speed. The dashed line shows write speed.")
            }
        }
    }

    private func stats(_ latest: DiskSample?) -> [[PerformanceStat]] {
        [[PerformanceStat(label: "Active time", value: PerformanceFormat.percent(latest?.active ?? 0),
                          detail: PerformanceDevice.disk(diskID).activityDescription),
         PerformanceStat(label: "Avg response time", value: latest?.latencyMs.map { String(format: "%.1f ms", $0) } ?? "–",
                         detail: "Average time to complete a read or write request.")],
         [PerformanceStat(label: "Read speed", value: PerformanceFormat.rate(latest?.read ?? 0),
                         marker: PerformanceDevice.disk(diskID).tint, detail: "Data read from the disk each second."),
         PerformanceStat(label: "Write speed", value: PerformanceFormat.rate(latest?.write ?? 0),
                         marker: PerformanceDevice.disk(diskID).tint, dashed: true,
                         detail: "Data written to the disk each second.")]]
    }

    private func facts(for disk: PhysicalDisk) -> [PerformanceFact] {
        [PerformanceFact(label: "Capacity", value: PerformanceFormat.capacity(disk.sizeBytes)),
         PerformanceFact(label: "Available", value: PerformanceFormat.capacity(disk.availableBytes)),
         PerformanceFact(label: "System disk", value: disk.isSystem ? "Yes" : "No"),
         PerformanceFact(label: "Type", value: store.diskType(disk) ?? "–"),
         PerformanceFact(label: "Encryption", value: encryption(of: disk))]
    }

    /// FileVault state for the startup disk (from `fdesetup`); the volumes' own encryption flag for other disks.
    private func encryption(of disk: PhysicalDisk) -> String {
        if disk.isSystem { return store.fileVault.map { $0 ? "FileVault on" : "FileVault off" } ?? "–" }
        return disk.isEncrypted ? "Encrypted" : "Not encrypted"
    }
}
