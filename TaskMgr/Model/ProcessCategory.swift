//
//  ProcessCategory.swift
//  TaskMgr
//
//  The three top-level sections of the Processes list, matching Windows Task Manager.
//

import TaskMgrCore

typealias ProcessCategory = ProcessKind

extension ProcessKind {
    /// Stable identifier for the section header row. The `cat:` prefix keeps it from colliding with group ids.
    var id: String { "cat:\(rawValue)" }

    /// Header text shown in the list.
    var title: String {
        switch self {
        case .apps: tr("Apps")
        case .background: tr("Background processes")
        case .macOS: tr("macOS processes")
        }
    }
}
