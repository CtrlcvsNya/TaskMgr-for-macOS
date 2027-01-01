//
//  ProcessCounts.swift
//  TaskMgr
//
//  How many processes and threads are running.
//

import Foundation
import Darwin
import TaskMgrCore

/// Counts processes and threads through libproc.
nonisolated enum ProcessCounts {
    /// Total processes, and the threads of every process macOS lets us inspect.
    static func read() -> (processes: Int, threads: Int) {
        let pids = ProcessSampler.processIDs()
        let size = Int32(MemoryLayout<proc_taskinfo>.size)
        var threads = 0
        for pid in pids where pid > 0 {
            var info = proc_taskinfo()
            if proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &info, size) == size {
                threads += Int(info.pti_threadnum)
            }
        }
        return (pids.count, threads)
    }
}
