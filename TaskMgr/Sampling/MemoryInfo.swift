//
//  MemoryInfo.swift
//  TaskMgr
//
//  Memory type and module details reported by System Information.
//

import Foundation

nonisolated struct MemoryInfo: Sendable {
    let type: String?
    let manufacturer: String?
    let speed: String?
    let slots: (used: Int, total: Int)?

    /// Called once off the main thread. Apple silicon reports one bank, Intel may list DIMMs.
    static func read() -> MemoryInfo? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        process.arguments = ["SPMemoryDataType", "-json", "-timeout", "5"]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return nil }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0,
              let report = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let banks = report["SPMemoryDataType"] as? [[String: Any]] else { return nil }

        let modules = banks.flatMap { $0["_items"] as? [[String: Any]] ?? [] }
        let populated = (modules.isEmpty ? banks : modules).filter { $0["dimm_type"] != nil }
        func common(_ key: String) -> String? {
            let values = Set(populated.compactMap { $0[key] as? String }.filter { !$0.isEmpty })
            return values.count == 1 ? values.first : nil
        }
        return MemoryInfo(type: common("dimm_type"), manufacturer: common("dimm_manufacturer"),
                          speed: common("dimm_speed"),
                          slots: modules.isEmpty ? nil : (populated.count, modules.count))
    }
}
