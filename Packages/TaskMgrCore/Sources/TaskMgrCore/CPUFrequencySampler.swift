//
//  CPUFrequencySampler.swift
//  TaskMgrCore
//
//  Average active CPU frequency on Apple silicon.
//

import Foundation
import IOKit

public actor CPUFrequencySampler {
    public nonisolated let maximumHz: Int
    private let report: CPUReport
    private let frequencies: [String: [Int]]
    private var previous: [String: [Int64]]?

    public init?() {
        let pmgr = IORegistryEntryFromPath(kIOMainPortDefault, "IODeviceTree:/arm-io/pmgr")
        guard pmgr != 0 else { return nil }
        defer { IOObjectRelease(pmgr) }
        guard let report = CPUReport(), let cores = report.read() else { return nil }

        // Each core type has its own frequency ladder. Validate it against the
        // active states before using it, as these registry keys vary by chip.
        var tables: [String: [Int]] = [:]
        for (type, id) in ["ECPU": 1, "PCPU": 5, "MCPU": 22] {
            let key = "voltage-states\(id)-sram" as CFString
            if let data = IORegistryEntryCreateCFProperty(pmgr, key, nil, 0)?.takeRetainedValue() as? Data {
                tables[type] = Self.decodeTable(data)
            }
        }
        var frequencies: [String: [Int]] = [:]
        for (name, states) in cores {
            guard let type = name.split(separator: "_").last?.prefix(4),
                  let table = tables[String(type)], table.count == states.count else { return nil }
            frequencies[name] = table
        }
        guard let maximumHz = frequencies.values.compactMap(\.last).max() else { return nil }
        self.maximumHz = maximumHz
        self.frequencies = frequencies
        self.report = report
    }

    /// Read once per utilization sample. The first reading establishes the baseline.
    public func sample() -> Int? {
        let current = report.read()
        defer { previous = current }
        guard let previous, let current else { return nil }
        return Self.averageHz(frequencies: frequencies, previous: previous, current: current)
    }

    public func reset() {
        previous = nil
    }

    /// Little-endian pairs of UInt32 frequency (Hz or kHz) and voltage.
    static func decodeTable(_ data: Data) -> [Int]? {
        guard !data.isEmpty, data.count.isMultiple(of: 8) else { return nil }
        return data.withUnsafeBytes { bytes in
            var table: [Int] = []
            for offset in stride(from: 0, to: bytes.count, by: 8) {
                let raw = Int(UInt32(littleEndian: bytes.loadUnaligned(fromByteOffset: offset, as: UInt32.self)))
                let hz = raw < 10_000_000 ? raw * 1_000 : raw
                guard (100_000_000...10_000_000_000).contains(hz), hz > (table.last ?? 0) else { return nil }
                table.append(hz)
            }
            return table
        }
    }

    /// Weight by time spent in each active state across all cores. A sleeping
    /// core adds no weight, and a reset counter invalidates just this interval.
    static func averageHz(frequencies: [String: [Int]], previous: [String: [Int64]],
                          current: [String: [Int64]]) -> Int? {
        guard current.count == frequencies.count, previous.count == frequencies.count else { return nil }
        var weighted = 0.0, active = 0.0
        for (name, table) in frequencies {
            guard let last = previous[name], let now = current[name],
                  last.count == table.count, now.count == table.count else { return nil }
            for i in table.indices {
                guard last[i] >= 0, now[i] >= last[i] else { return nil }
                let time = Double(now[i] - last[i])
                weighted += Double(table[i]) * time
                active += time
            }
        }
        return active > 0 ? Int((weighted / active).rounded()) : nil
    }
}

/// IOReport is an optional, undocumented system interface. Resolve the symbols
/// once and keep the subscription alive for the lifetime of the sampler.
private struct CPUReport {
    private static let library = dlopen("/usr/lib/libIOReport.dylib", RTLD_LAZY)

    private static func lookup<T>(_ name: String) -> T? {
        guard let library, let symbol = dlsym(library, name) else { return nil }
        return unsafeBitCast(symbol, to: T.self)
    }

    private typealias CopyGroup = @convention(c) (CFString, CFString, UInt64, UInt64, UInt64) -> Unmanaged<CFDictionary>?
    private typealias Subscribe = @convention(c) (CFTypeRef?, CFDictionary, UnsafeMutablePointer<Unmanaged<CFDictionary>?>, UInt64, CFTypeRef?) -> Unmanaged<CFTypeRef>?
    private typealias Samples = @convention(c) (CFTypeRef, CFDictionary, CFTypeRef?) -> Unmanaged<CFDictionary>?
    private typealias Name = @convention(c) (CFDictionary) -> Unmanaged<CFString>?
    private typealias Count = @convention(c) (CFDictionary) -> Int32
    private typealias State = @convention(c) (CFDictionary, Int32) -> Unmanaged<CFString>?
    private typealias Residency = @convention(c) (CFDictionary, Int32) -> Int64

    private let subscription: CFTypeRef
    private let channels: CFDictionary
    private let samples: Samples
    private let name: Name
    private let count: Count
    private let state: State
    private let residency: Residency

    init?() {
        var active: Unmanaged<CFDictionary>?
        guard let copy: CopyGroup = Self.lookup("IOReportCopyChannelsInGroup"),
              let subscribe: Subscribe = Self.lookup("IOReportCreateSubscription"),
              let samples: Samples = Self.lookup("IOReportCreateSamples"),
              let name: Name = Self.lookup("IOReportChannelGetChannelName"),
              let count: Count = Self.lookup("IOReportStateGetCount"),
              let state: State = Self.lookup("IOReportStateGetNameForIndex"),
              let residency: Residency = Self.lookup("IOReportStateGetResidency"),
              let group = copy("CPU Stats" as CFString, "CPU Core Performance States" as CFString, 0, 0, 0)?.takeRetainedValue(),
              let subscription = subscribe(nil, group, &active, 0, nil)?.takeRetainedValue(),
              let channels = active?.takeRetainedValue() else { return nil }
        self.subscription = subscription
        self.channels = channels
        self.samples = samples
        self.name = name
        self.count = count
        self.state = state
        self.residency = residency
    }

    func read() -> [String: [Int64]]? {
        guard let data = samples(subscription, channels, nil)?.takeRetainedValue(),
              let cores = (data as NSDictionary)["IOReportChannels"] as? [NSDictionary] else { return nil }
        var result: [String: [Int64]] = [:]
        for core in cores {
            let channel = core as CFDictionary
            let size = count(channel)
            guard let key = name(channel)?.takeUnretainedValue() as String?,
                  result[key] == nil, (1...128).contains(size) else { return nil }
            var times: [Int64] = []
            for index in 0..<size {
                guard let label = state(channel, index)?.takeUnretainedValue() as String? else { return nil }
                if label == "IDLE" || label == "OFF" || label == "DOWN" { continue }
                times.append(residency(channel, index))
            }
            result[key] = times
        }
        return result
    }
}
