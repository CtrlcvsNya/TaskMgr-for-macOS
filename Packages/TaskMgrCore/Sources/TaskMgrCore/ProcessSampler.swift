//
//  ProcessSampler.swift
//  TaskMgrCore
//
//  Samples every running process through libproc.
//

import Foundation
import Darwin

/// Samples every process via libproc (`proc_listallpids` + `proc_pid_rusage`).
///
/// Call `sample()` on a timer. Rates are deltas between consecutive calls, so the first call reports zero
/// rates; call it once to prime the sampler and then once per interval.
///
/// The sampler is an actor because it keeps state between calls (previous counters and a name cache).
public actor ProcessSampler {

    private struct Reading {
        let start: UInt64
        let name: String
        let cpuTicks: UInt64
        let read: UInt64
        let written: UInt64
    }

    private var previous: [Int32: Reading] = [:]
    private var previousTime: UInt64?
    private let secondsPerTick: Double
    private let cores = Double(max(1, ProcessInfo.processInfo.activeProcessorCount))

    public init() {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        secondsPerTick = Double(info.numer) / Double(info.denom) / 1e9
    }

    /// A pid can be recycled between samples. Only carry forward a name or
    /// subtract counters if the kernel's process start timestamp also matches.
    public func sample() -> [ProcessSnapshot] {
        let now = mach_absolute_time()
        let ticks = now - (previousTime ?? now)
        let cpuScale = ticks == 0 ? 0 : 100 / (Double(ticks) * cores)
        let ioScale = ticks == 0 ? 0 : 1 / (Double(ticks) * secondsPerTick)
        let pids = Self.processIDs()
        var current = Dictionary<Int32, Reading>(minimumCapacity: pids.count)
        var snapshots: [ProcessSnapshot] = []
        snapshots.reserveCapacity(pids.count)

        for pid in pids where pid > 0 {
            guard let usage = resourceUsage(of: pid) else { continue }
            let start = usage.ri_proc_start_abstime
            let prior = previous[pid].flatMap { $0.start == start ? $0 : nil }
            let reading = Reading(start: start, name: prior?.name ?? name(for: pid),
                                  cpuTicks: usage.ri_user_time &+ usage.ri_system_time,
                                  read: usage.ri_diskio_bytesread, written: usage.ri_diskio_byteswritten)
            current[pid] = reading
            let baseline = prior ?? reading
            snapshots.append(ProcessSnapshot(
                pid: pid, startTime: start, name: reading.name,
                cpuPercent: Self.delta(reading.cpuTicks, baseline.cpuTicks) * cpuScale,
                memoryBytes: usage.ri_phys_footprint,
                diskReadBytesPerSec: Self.delta(reading.read, baseline.read) * ioScale,
                diskWriteBytesPerSec: Self.delta(reading.written, baseline.written) * ioScale))
        }
        previous = current
        previousTime = now
        return snapshots
    }

    static func delta(_ current: UInt64, _ previous: UInt64) -> Double {
        current >= previous ? Double(current - previous) : 0
    }

    // MARK: - libproc helpers

    /// `proc_pid_rusage` (version 4) for one pid, or `nil` if the process is gone or not permitted.
    private func resourceUsage(of pid: Int32) -> rusage_info_v4? {
        var usage = rusage_info_v4()
        let result = withUnsafeMutablePointer(to: &usage) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(pid, RUSAGE_INFO_V4, $0)
            }
        }
        return result == 0 ? usage : nil
    }

    /// Share PID enumeration with the thread counter. Leave room for processes
    /// started between the size query and the actual read.
    public static func processIDs() -> [Int32] {
        let estimate = proc_listallpids(nil, 0)
        guard estimate > 0 else { return [] }
        var pids = [Int32](repeating: 0, count: Int(estimate) + 64)
        let count = pids.withUnsafeMutableBytes {
            proc_listallpids($0.baseAddress, Int32(clamping: $0.count))
        }
        guard count > 0 else { return [] }
        if count < pids.count { pids.removeLast(pids.count - Int(count)) }
        return pids
    }

    private func name(for pid: Int32) -> String {
        var buffer = [CChar](repeating: 0, count: 256)
        guard proc_name(pid, &buffer, UInt32(buffer.count)) > 0 else { return "pid \(pid)" }
        return String(cString: buffer)
    }
}
