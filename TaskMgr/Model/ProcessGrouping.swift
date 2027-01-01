//
//  ProcessGrouping.swift
//  TaskMgr
//
//  Turns a flat list of process snapshots into the grouped, categorized structure the list displays.
//

import Foundation
import TaskMgrCore

/// Builds `ProcessGroup`s from raw samples.
enum ProcessGrouping {
    private static var starts: [Int32: UInt64] = [:]

    /// The outermost `.app` bundle containing an executable, e.g. `/Applications/Claude.app`, or `nil`.
    nonisolated static func bundlePath(_ executable: String) -> String? {
        BundlePath.outermostApp(of: executable)
    }

    /// Groups `snapshots` by app bundle (or executable) and assigns each group a category.
    ///
    /// - Parameter regularApps: Bundle path → display name for running Dock apps. A group whose bundle
    ///   is in this map is an app; otherwise it is classified by where its executable lives.
    static func build(_ snapshots: [ProcessSnapshot], regularApps: [String: String]) -> [ProcessGroup] {
        var next = Dictionary<Int32, UInt64>(minimumCapacity: snapshots.count)
        var groups: [String: ProcessGroup] = [:]
        groups.reserveCapacity(snapshots.count)

        for process in snapshots {
            let pid = process.pid
            next[pid] = process.startTime
            if let old = starts.removeValue(forKey: pid), old != process.startTime { invalidate(pid) }
            let key = ProcessClassifier.classify(processName: process.name, executable: ProcessPaths.path(for: pid),
                                                 regularApps: regularApps)
            groups[key.id, default: ProcessGroup(id: key.id, name: key.name, category: key.kind,
                                                 iconPath: key.iconPath)].append(process)
        }

        // Entries left in the previous generation have exited.
        for pid in starts.keys { invalidate(pid) }
        starts = next
        return Array(groups.values)
    }

    private static func invalidate(_ pid: Int32) {
        ProcessPaths.remove(pid)
        ProcessOwners.remove(pid)
        ProcessArchitecture.remove(pid)
    }
}
