//
//  LaunchctlParser.swift
//  TaskMgrCore
//
//  Reads the job list printed by `launchctl print <domain>`.
//

import Foundation

/// One job from a launchd domain.
public struct LaunchctlJob: Equatable, Sendable {
    public let label: String
    /// The process id while the job is running, `nil` when it isn't.
    public let pid: Int32?
}

/// Parses `launchctl print` output.
public enum LaunchctlParser {
    /// Reads the `services = { … }` block: one `PID  status  label` line per job.
    ///
    /// launchd prints `-` or `0` as the PID of a job that isn't running. Per-launch `application.*` jobs
    /// (one for every open app) are skipped.
    public static func jobs(from output: String) -> [LaunchctlJob] {
        var jobs: [LaunchctlJob] = []
        var inBlock = false
        for line in output.split(whereSeparator: \.isNewline) {
            if !inBlock {
                inBlock = line.split(whereSeparator: \.isWhitespace) == ["services", "=", "{"]
                continue
            }
            let fields = line.split(maxSplits: 2, whereSeparator: \.isWhitespace)
            if fields.first == "}" { break }
            guard fields.count == 3 else { continue }
            let pid = Int32(fields[0])
            guard fields[0] == "-" || pid != nil else { continue }
            let label = fields[2].trimmingCharacters(in: .whitespaces)
            guard !label.isEmpty, !label.hasPrefix("application.") else { continue }
            jobs.append(LaunchctlJob(label: label, pid: pid.flatMap { $0 > 0 ? $0 : nil }))
        }
        return jobs
    }
}
