//
//  PerformanceFormat.swift
//  TaskMgr
//
//  Text formatting and axis scaling for the Performance page.
//

import Foundation

/// Formatting helpers for the Performance page.
enum PerformanceFormat {
    /// Use the logical ID from the sampler. Some machines only provide the ID.
    static func processorLabel(_ index: Int, type: String?) -> String {
        switch type {
        case "P": tr("CPU %@ · Performance core", String(index))
        case "E": tr("CPU %@ · Efficiency core", String(index))
        default: "CPU \(index)"
        }
    }

    /// "34%".
    static func percent(_ value: Double) -> String { String(format: "%.0f%%", value) }

    static func frequency(_ hz: Int) -> String { String(format: "%.2f GHz", Double(hz) / 1e9) }

    /// Disk read and write rates in bytes per second.
    static func rate(_ bytesPerSecond: Double) -> String {
        switch bytesPerSecond {
        case ..<1_000: "0 KB" + tr("/s")
        case ..<1_000_000: String(format: "%.0f KB%@", bytesPerSecond / 1e3, tr("/s"))
        case ..<1_000_000_000: String(format: "%.1f MB%@", bytesPerSecond / 1e6, tr("/s"))
        default: String(format: "%.1f GB%@", bytesPerSecond / 1e9, tr("/s"))
        }
    }

    /// A size in binary gigabytes with one decimal: "11.2 GB" (matches how Activity Monitor reports RAM).
    static func gigabytes(_ bytes: UInt64) -> String {
        String(format: "%.1f GB", Double(bytes) / 1_073_741_824)
    }

    static func usage(_ used: UInt64, of total: UInt64) -> String {
        String(format: "%.1f/%.1f GB", Double(used) / 1_073_741_824, Double(total) / 1_073_741_824)
    }

    static func memorySize(_ bytes: UInt64) -> String {
        if bytes >= 1_073_741_824 { return gigabytes(bytes) }
        return String(format: "%.0f MB", Double(bytes) / 1_048_576)
    }

    static func cacheSize(_ bytes: Int) -> String {
        bytes.isMultiple(of: 1_048_576) ? "\(bytes / 1_048_576) MB" : "\(bytes / 1_024) KB"
    }

    /// A disk capacity in decimal units, as Finder reports it: "494.4 GB".
    static func capacity(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    /// "3:12:44", or "2:03:12:44" once the Mac has been up for a day.
    static func uptime(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        let days = total / 86_400, hours = total % 86_400 / 3_600
        let minutes = total % 3_600 / 60, secs = total % 60
        return days > 0
            ? String(format: "%d:%02d:%02d:%02d", days, hours, minutes, secs)
            : String(format: "%d:%02d:%02d", hours, minutes, secs)
    }

    /// The smallest "nice" axis maximum (1, 2, 5 × a power of ten) that is at least `value`, and at least `floor`.
    static func niceMax(_ value: Double, floor minimum: Double) -> Double {
        let target = max(value, minimum)
        let magnitude = pow(10, (log10(target)).rounded(.down))
        for step in [1.0, 2.0, 5.0, 10.0] where step * magnitude >= target { return step * magnitude }
        return 10 * magnitude
    }

    /// Choose a round bit-rate label while leaving the plot and samples in bytes per second.
    static func networkMax(_ peak: Double) -> Double {
        niceMax(peak * 8, floor: 100_000) / 8
    }

    /// "Nominal", "Fair", "Serious" or "Critical".
    static func thermalState(_ state: ProcessInfo.ThermalState) -> String {
        switch state {
        case .nominal: tr("Nominal")
        case .fair: tr("Fair")
        case .serious: tr("Serious")
        case .critical: tr("Critical")
        @unknown default: tr("Unknown")
        }
    }
}
