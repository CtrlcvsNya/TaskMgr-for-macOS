//
//  EnergySampler.swift
//  TaskMgr
//
//  Per-process power draw from the kernel's cumulative energy counter.
//

import Foundation
import Darwin

/// Per-process power draw in watts, from the kernel's cumulative energy counter (`ri_energy_nj`).
nonisolated final class EnergySampler {
    private var previous: [Int32: (start: UInt64, energy: UInt64)] = [:]
    private var lastTime: UInt64?

    /// Nanojoules per nanosecond are watts. Ignore new processes and reset counters.
    func sample(pids: [Int32]) -> [Int32: Double]? {
        let now = DispatchTime.now().uptimeNanoseconds
        let elapsed = Double(now - (lastTime ?? now))
        var current: [Int32: (start: UInt64, energy: UInt64)] = [:]
        current.reserveCapacity(pids.count)
        var watts: [Int32: Double] = [:]
        watts.reserveCapacity(previous.count)

        for pid in pids where pid > 0 {
            var usage = rusage_info_v6()
            let status = withUnsafeMutablePointer(to: &usage) {
                $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                    proc_pid_rusage(pid, RUSAGE_INFO_V6, $0)
                }
            }
            guard status == 0 else { continue }
            current[pid] = (usage.ri_proc_start_abstime, usage.ri_energy_nj)
            guard elapsed > 0, let old = previous[pid], old.start == usage.ri_proc_start_abstime,
                  usage.ri_energy_nj >= old.energy else { continue }
            watts[pid] = Double(usage.ri_energy_nj - old.energy) / elapsed
        }
        previous = current
        lastTime = now
        return elapsed > 0 ? watts : nil
    }
}
