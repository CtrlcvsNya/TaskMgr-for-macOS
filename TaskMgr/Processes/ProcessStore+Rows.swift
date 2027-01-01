//
//  ProcessStore+Rows.swift
//  TaskMgr
//
//  Turns the store's groups into the flat, sorted, filtered rows the list renders.
//

import Foundation
import TaskMgrCore

extension ProcessStore {

    /// Machine-wide totals for the column headers.
    var headerTotals: HeaderTotals {
        let count = groups.reduce(0) { $0 + $1.processes.count }
        // Totals come from whole-machine counters, as Activity Monitor reports them. Summing the rows would
        // be wrong for memory: footprints overlap (shared and compressed pages) and can exceed 100%.
        guard let system else { return HeaderTotals(processCount: count) }
        return HeaderTotals(cpu: system.cpu, memoryPercent: system.memPct, disk: system.disk,
                            network: system.net, processCount: count)
    }

    /// The visible rows: sections, then groups sorted by the active column, with expanded groups
    /// followed by their children. Search expands matches. A PID lookup targets only that process.
    func rows(matching query: String) -> [ProcessRow] {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let searching = !text.isEmpty
        if let pid = Int32(text) {
            for group in groups {
                if let process = group.processes.first(where: { $0.pid == pid }) {
                    return [childRow(process, iconPath: group.iconPath)]
                }
            }
        }
        let source = filtered(by: text)
        var rows: [ProcessRow] = []

        for category in ProcessCategory.allCases {
            let groups = source.filter { $0.category == category }
            guard !groups.isEmpty else { continue }

            let categoryOpen = searching || expanded.contains(category.id)
            rows.append(ProcessRow(id: category.id, kind: .category, title: "\(category.title) (\(groups.count))",
                                   iconPath: nil, expandable: true, expanded: categoryOpen))
            guard categoryOpen else { continue }

            for group in sorted(groups) {
                rows.append(groupRow(group, searching: searching))
                let hasChildren = group.processes.count > 1
                if hasChildren && (searching || expanded.contains(group.id)) {
                    rows += sorted(group.processes).map { childRow($0, iconPath: group.iconPath) }
                }
            }
        }
        return rows
    }

    // MARK: Row construction

    private func groupRow(_ group: ProcessGroup, searching: Bool) -> ProcessRow {
        let pids = group.processes.map(\.pid)
        let hasChildren = group.processes.count > 1
        var row = ProcessRow(
            id: group.id, kind: .group,
            title: hasChildren ? "\(group.name) (\(group.processes.count))" : group.name,
            iconPath: group.iconPath,
            expandable: hasChildren,
            expanded: hasChildren && (searching || expanded.contains(group.id)),
            metrics: .init(cpu: group.cpu, memory: group.memory, disk: group.disk,
                           network: network(pids), gpu: gpu(pids), watts: power(pids)))
        row.efficient = !pids.isEmpty && pids.allSatisfy { efficiency.contains($0) }
        row.unresponsive = pids.contains { unresponsive.contains($0) }
        return row
    }

    private func childRow(_ process: ProcessSnapshot, iconPath: String?) -> ProcessRow {
        var row = ProcessRow(
            id: "pid:\(process.pid)", kind: .child, title: process.name, iconPath: iconPath,
            expandable: false, expanded: false,
            metrics: .init(cpu: process.cpuPercent, memory: process.memoryBytes, disk: process.diskBytesPerSec,
                           network: networkBps[process.pid] ?? 0, gpu: gpuPct[process.pid] ?? 0,
                           watts: watts[process.pid] ?? 0))
        row.efficient = efficiency.contains(process.pid)
        row.unresponsive = unresponsive.contains(process.pid)
        return row
    }

    // MARK: Filtering and sorting

    func loadPublishers(for paths: [String]) async {
        let missing = paths.filter { publishers[$0] == nil }
        guard !missing.isEmpty else { return }
        let found = await Publisher.names(at: missing)
        publishers.merge(found) { _, new in new }
    }

    /// A publisher or app name matches the whole group. Helper names match individual processes.
    private func filtered(by query: String) -> [ProcessGroup] {
        guard !query.isEmpty else { return groups }
        return groups.compactMap { group in
            if group.name.localizedCaseInsensitiveContains(query) { return group }
            if let path = group.iconPath, let name = publishers[path], name != "Unknown",
               name.localizedCaseInsensitiveContains(query) { return group }
            let hits = group.processes.filter { $0.name.localizedCaseInsensitiveContains(query) }
            guard !hits.isEmpty else { return nil }
            return group.subset(hits)
        }
    }

    private func sorted(_ groups: [ProcessGroup]) -> [ProcessGroup] {
        switch sortKey {
        case .name: return groups.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .cpu: return groups.sorted { $0.cpu > $1.cpu }
        case .memory: return groups.sorted { $0.memory > $1.memory }
        case .disk: return groups.sorted { $0.disk > $1.disk }
        case .network: return ranked(groups, by: network)
        case .gpu: return ranked(groups, by: gpu)
        case .energy: return ranked(groups, by: power)
        }
    }

    /// Compute each sort key once, outside the comparison loop.
    private func ranked(_ groups: [ProcessGroup], by metric: ([Int32]) -> Double) -> [ProcessGroup] {
        let scored = groups.map { (group: $0, score: metric($0.processes.map(\.pid))) }
        return scored.sorted { $0.score > $1.score }.map(\.group)
    }

    private func sorted(_ processes: [ProcessSnapshot]) -> [ProcessSnapshot] {
        processes.sorted { a, b in
            switch sortKey {
            case .name: return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            case .cpu: return a.cpuPercent > b.cpuPercent
            case .memory: return a.memoryBytes > b.memoryBytes
            case .disk: return a.diskBytesPerSec > b.diskBytesPerSec
            case .network: return (networkBps[a.pid] ?? 0) > (networkBps[b.pid] ?? 0)
            case .gpu: return (gpuPct[a.pid] ?? 0) > (gpuPct[b.pid] ?? 0)
            case .energy: return (watts[a.pid] ?? 0) > (watts[b.pid] ?? 0)
            }
        }
    }
}
