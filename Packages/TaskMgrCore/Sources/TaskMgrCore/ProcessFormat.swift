//
//  ProcessFormat.swift
//  TaskMgrCore
//
//  Text formatting for the numbers shown in the Processes list.
//

import Foundation

/// Pure formatting helpers, kept out of the views so they are easy to test and reuse on other pages.
public enum ProcessFormat {
    /// "12%" for whole-machine totals.
    public static func percent(_ value: Double) -> String { String(format: "%.0f%%", value) }

    /// "0.4%" for a single row's CPU or GPU share.
    public static func rowPercent(_ value: Double) -> String {
        value < 0.05 ? "0%" : String(format: "%.1f%%", value)
    }

    /// "1.2 MB/s", or "0 MB/s" when idle.
    public static func disk(_ bytesPerSecond: Double, suffix: String = "/s") -> String {
        (bytesPerSecond < 50_000 ? "0 MB" : String(format: "%.1f MB", bytesPerSecond / 1e6)) + suffix
    }

    /// Network counters are bytes per second. Display decimal bit rates at a readable scale.
    public static func network(_ bytesPerSecond: Double) -> String {
        let rate = bitRate(bytesPerSecond)
        return "\(rate.value) \(rate.unit)"
    }

    /// The device list shares one suffix when both directions have the same unit.
    public static func networkSummary(sent: Double, received: Double,
                                      sendLabel: String = "S:", receiveLabel: String = "R:") -> String {
        let send = bitRate(sent), receive = bitRate(received)
        if send.unit == receive.unit || send.value == "0" || receive.value == "0" {
            let unit = receive.value == "0" ? send.unit : receive.unit
            return "\(sendLabel) \(send.value)  \(receiveLabel) \(receive.value) \(unit)"
        }
        return "\(sendLabel) \(send.value) \(send.unit)  \(receiveLabel) \(receive.value) \(receive.unit)"
    }

    private static func bitRate(_ bytesPerSecond: Double) -> (value: String, unit: String) {
        let bits = bytesPerSecond * 8
        guard bits.isFinite, bits >= 0.5 else { return ("0", "Kbps") }
        if bits < 999.5 { return (String(format: "%.0f", bits), "bps") }

        // Promote a rounded 1000 to the next unit.
        var rate = bits / 1_000
        var unit = "Kbps"
        for next in ["Mbps", "Gbps", "Tbps"] {
            guard rate >= 999.5 else { break }
            rate /= 1_000
            unit = next
        }
        return (String(format: rate >= 100 ? "%.0f" : "%.1f", rate), unit)
    }

    /// Memory either as a size ("1.5 GB") or as a share of installed RAM ("9.3%").
    public static func memory(_ bytes: UInt64, asPercent: Bool, installed: Double) -> String {
        asPercent ? rowPercent(Double(bytes) / installed * 100) : Format.bytes(bytes)
    }

    // MARK: Energy impact

    /// Labels for the five energy levels, lowest first.
    public static let energyLabels = ["Very low", "Low", "Moderate", "High", "Very high"]

    /// Maps a power draw in watts to an energy level, `0` (Very low) through `4` (Very high).
    public static func energyLevel(watts: Double) -> Int {
        switch watts {
        case ..<0.05: 0
        case ..<0.3: 1
        case ..<1: 2
        case ..<3: 3
        default: 4
        }
    }
}
