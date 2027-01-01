//
//  ProcessGroup.swift
//  TaskMgr
//
//  One row's worth of related processes, e.g. an app plus all of its helper processes.
//

import Foundation
import TaskMgrCore

/// Processes that belong together, shown as one expandable row.
///
/// Grouping follows the outermost `.app` bundle, so "Google Chrome Helper (Renderer)" rolls up under
/// "Google Chrome". Executables outside any bundle become single-process groups.
struct ProcessGroup: Identifiable {
    /// The bundle path, executable path, or `name:<name>` for processes whose path can't be read.
    let id: String
    let name: String
    let category: ProcessCategory
    /// Path used to look up the row icon (bundle, executable, or `nil` for the generic icon).
    let iconPath: String?
    private(set) var processes: [ProcessSnapshot] = []
    private(set) var cpu = 0.0
    private(set) var memory: UInt64 = 0
    private(set) var disk = 0.0

    init(id: String, name: String, category: ProcessCategory, iconPath: String?) {
        self.id = id
        self.name = name
        self.category = category
        self.iconPath = iconPath
    }

    /// Aggregate once while building the group. Sorting and drawing only read totals.
    mutating func append(_ process: ProcessSnapshot) {
        processes.append(process)
        cpu += process.cpuPercent
        memory += process.memoryBytes
        disk += process.diskBytesPerSec
    }

    func subset(_ members: [ProcessSnapshot]) -> ProcessGroup {
        var result = ProcessGroup(id: id, name: name, category: category, iconPath: iconPath)
        result.processes.reserveCapacity(members.count)
        for process in members { result.append(process) }
        return result
    }
}
