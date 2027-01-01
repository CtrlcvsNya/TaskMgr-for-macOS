//
//  ProcessArchitecture.swift
//  TaskMgr
//
//  Which CPU architecture a process runs as, cached per pid.
//

import Foundation
import Darwin

/// "Apple" for native Apple-silicon code, "Intel" for x86-64 code (natively on an Intel Mac, or translated by Rosetta).
enum ProcessArchitecture {
    private static var cache: [Int32: String] = [:]
    private static let translatedFlag: Int32 = 0x00020000   // P_TRANSLATED
    private static let isAppleSilicon = Sysctl.int("hw.optional.arm64") == 1

    static func label(for pid: Int32) -> String {
        if let hit = cache[pid] { return hit }
        // Intel hosts cannot run ARM processes, so no per-PID sysctl is needed there.
        guard isAppleSilicon else { return "Intel" }
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.size
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        let label: String
        if sysctl(&mib, 4, &info, &size, nil, 0) == 0, size == MemoryLayout<kinfo_proc>.size {
            let translated = info.kp_proc.p_flag & translatedFlag != 0
            label = translated ? "Intel" : "Apple"
        } else {
            return "–"
        }
        cache[pid] = label
        return label
    }

    static func remove(_ pid: Int32) {
        cache.removeValue(forKey: pid)
    }
}
