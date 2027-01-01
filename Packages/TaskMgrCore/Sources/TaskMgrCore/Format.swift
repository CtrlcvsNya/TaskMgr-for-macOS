//
//  Format.swift
//  TaskMgrCore
//
//  Human-readable sizes and rates.
//

import Foundation

/// Formatting helpers shared by the app and the command-line sampler.
public enum Format {
    /// A memory size in the style Activity Monitor uses, e.g. "1.5 GB".
    public static func bytes(_ bytes: UInt64) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(clamping: bytes), countStyle: .memory)
    }

    /// A transfer rate, e.g. "3.2 MB/s", or "0 MB/s" when idle.
    public static func rate(_ bytesPerSecond: Double) -> String {
        guard bytesPerSecond.isFinite, bytesPerSecond >= 1 else { return "0 MB/s" }
        let count = bytesPerSecond >= Double(Int64.max) ? Int64.max : Int64(bytesPerSecond)
        return ByteCountFormatter.string(fromByteCount: count, countStyle: .file) + "/s"
    }
}
