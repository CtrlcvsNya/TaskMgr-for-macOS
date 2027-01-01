//
//  HardwareInfo.swift
//  TaskMgr
//
//  Static facts about this Mac's CPU and memory, read once.
//

import Foundation
import IOKit

/// What this Mac is made of. Values don't change while the app runs, so they are read once.
nonisolated struct HardwareInfo: Sendable {
    /// Marketing name of the processor, e.g. "Apple M2" or "Intel(R) Core(TM) i7".
    let processorName: String
    let physicalCores: Int
    let logicalCores: Int
    /// Core split on Apple silicon (performance / efficiency); `nil` on Intel.
    let performanceCores: Int?
    let efficiencyCores: Int?
    /// "P" or "E" keyed by logical CPU number. Registry order varies between Macs.
    let coreTypes: [Int: String]
    let isAppleSilicon: Bool
    /// Fixed base clock from sysctl when available, typically on Intel Macs.
    let nominalFrequencyHz: Int?
    let virtualizationSupported: Bool
    let packages: Int?
    let l1Cache: Int?
    let l2Cache: Int?
    let l3Cache: Int?
    let memoryBytes: UInt64
    let usableMemoryBytes: UInt64
    let pageSize: Int

    static let current = HardwareInfo()

    private init() {
        processorName = Sysctl.string("machdep.cpu.brand_string") ?? "Processor"
        physicalCores = Sysctl.int("hw.physicalcpu") ?? ProcessInfo.processInfo.processorCount
        logicalCores = Sysctl.int("hw.logicalcpu") ?? ProcessInfo.processInfo.processorCount
        performanceCores = Sysctl.int("hw.perflevel0.physicalcpu")
        efficiencyCores = Sysctl.int("hw.perflevel1.physicalcpu")
        isAppleSilicon = Sysctl.int("hw.optional.arm64") == 1
        coreTypes = isAppleSilicon ? Self.readCoreTypes() : [:]
        nominalFrequencyHz = Sysctl.int("hw.cpufrequency").flatMap { $0 > 0 ? $0 : nil }
        virtualizationSupported = Sysctl.int("kern.hv_support") == 1
        packages = Sysctl.int("hw.packages")
        let caches = Self.cacheTotals()
        l1Cache = caches?.l1
        l2Cache = caches?.l2
        l3Cache = Sysctl.int("hw.l3cachesize")
        memoryBytes = ProcessInfo.processInfo.physicalMemory
        let usable = Sysctl.int("hw.memsize_usable").flatMap { $0 > 0 ? UInt64($0) : nil }
        usableMemoryBytes = min(memoryBytes, usable ?? memoryBytes)
        pageSize = Int(getpagesize())
    }

    /// Each core has its own instruction and data caches. Each cluster shares one L2.
    private static func cacheTotals() -> (l1: Int, l2: Int)? {
        guard let levels = Sysctl.int("hw.nperflevels"), levels > 0 else { return nil }
        var l1 = 0, l2 = 0
        for level in 0..<levels {
            let prefix = "hw.perflevel\(level)."
            guard let cores = Sysctl.int(prefix + "physicalcpu"),
                  let instructions = Sysctl.int(prefix + "l1icachesize"),
                  let data = Sysctl.int(prefix + "l1dcachesize"),
                  let shared = Sysctl.int(prefix + "l2cachesize"),
                  let group = Sysctl.int(prefix + "cpusperl2"), group > 0 else { return nil }
            l1 += cores * (instructions + data)
            l2 += ((cores + group - 1) / group) * shared
        }
        return (l1, l2)
    }

    private static func readCoreTypes() -> [Int: String] {
        let cpus = IORegistryEntryFromPath(kIOMainPortDefault, "IODeviceTree:/cpus")
        guard cpus != 0 else { return [:] }
        defer { IOObjectRelease(cpus) }
        var iterator: io_iterator_t = 0
        guard IORegistryEntryGetChildIterator(cpus, "IODeviceTree", &iterator) == KERN_SUCCESS else { return [:] }
        defer { IOObjectRelease(iterator) }
        var result: [Int: String] = [:]
        var cpu = IOIteratorNext(iterator)
        while cpu != 0 {
            defer { IOObjectRelease(cpu); cpu = IOIteratorNext(iterator) }
            guard let id = IORegistryEntryCreateCFProperty(cpu, "logical-cpu-id" as CFString, nil, 0)?
                    .takeRetainedValue() as? NSNumber,
                  let type = IORegistryEntryCreateCFProperty(cpu, "cluster-type" as CFString, nil, 0)?
                    .takeRetainedValue() as? Data else { continue }
            if type.first == 0x50 { result[id.intValue] = "P" }
            if type.first == 0x45 { result[id.intValue] = "E" }
        }
        return result
    }

    /// "Apple silicon (arm64)" or "Intel (x86_64)".
    var architecture: String { isAppleSilicon ? "Apple silicon (arm64)" : "Intel (x86_64)" }

    /// "8 (4 performance, 4 efficiency)" on Apple silicon, just the count elsewhere.
    var coreSummary: String {
        if let p = performanceCores, let e = efficiencyCores, p + e > 0 {
            return "\(physicalCores) (\(p)P + \(e)E)"
        }
        return "\(physicalCores)"
    }
}
