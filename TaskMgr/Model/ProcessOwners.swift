//
//  ProcessOwners.swift
//  TaskMgr
//
//  Which user account owns each process, cached per pid.
//

import Foundation
import Darwin

/// Owner user ids by pid, read with `proc_pidinfo` and cached until the pid disappears.
/// Only touched from the main actor.
enum ProcessOwners {
    private static var cache: [Int32: uid_t] = [:]

    /// The uid that owns `pid`, or 0 if macOS won't say.
    static func uid(for pid: Int32) -> uid_t {
        if let hit = cache[pid] { return hit }
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { return 0 }
        cache[pid] = info.pbi_uid
        return info.pbi_uid
    }

    static func remove(_ pid: Int32) {
        cache.removeValue(forKey: pid)
    }
}
