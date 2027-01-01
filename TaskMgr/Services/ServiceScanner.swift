//
//  ServiceScanner.swift
//  TaskMgr
//
//  Lists launchd jobs and starts, stops and restarts them.
//

import Foundation
import TaskMgrCore

/// Reads and controls launchd services. Everything here blocks: call off the main thread.
nonisolated enum ServiceScanner {

    // MARK: Listing

    /// Jobs in the system domain and in the current user's GUI domain.
    static func scan() -> [ServiceItem] {
        let descriptions = descriptionsByLabel()
        let uid = getuid()
        var items: [ServiceItem] = []
        for domain in ["system", "gui/\(uid)"] {
            let result = run("/bin/launchctl", ["print", domain])
            guard result.status == 0 else { continue }
            let jobs = LaunchctlParser.jobs(from: result.output)
            items.reserveCapacity(items.count + jobs.count)
            for entry in jobs {
                items.append(ServiceItem(label: entry.label, domain: domain, pid: entry.pid,
                                         description: descriptions[entry.label] ?? readableName(entry.label)))
            }
        }
        return items
    }

    // MARK: Control

    enum Action { case start, stop, restart }

    /// Runs `action` on `service`. System jobs need an administrator password, so they go through the standard
    /// macOS prompt. Returns an error message, or `nil` on success.
    static func perform(_ action: Action, on service: ServiceItem, strings: AppStrings) -> String? {
        let arguments: [String]
        switch action {
        case .start: arguments = ["kickstart", service.target]
        case .restart: arguments = ["kickstart", "-k", service.target]
        case .stop: arguments = ["kill", "SIGTERM", service.target]
        }
        let result: (status: Int32, output: String)
        if service.isSystem {
            // Pass labels as data, including any apostrophes or quotation marks.
            let script = """
            on run argv
                set commandLine to "/bin/launchctl"
                repeat with argumentValue in argv
                    set commandLine to commandLine & " " & quoted form of (contents of argumentValue)
                end repeat
                do shell script commandLine with administrator privileges
            end run
            """
            result = run("/usr/bin/osascript", ["-e", script] + arguments)
        } else {
            result = run("/bin/launchctl", arguments)
        }
        if result.status == 0 { return nil }
        return result.output.isEmpty ? String(format: strings.text("launchctl failed (%@)."), String(result.status)) : result.output
    }

    // MARK: Descriptions

    /// Friendly names from the launchd property lists on disk: the app or program a job runs.
    private static func descriptionsByLabel() -> [String: String] {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let directories = ["/System/Library/LaunchDaemons", "/Library/LaunchDaemons", "/System/Library/LaunchAgents",
                           "/Library/LaunchAgents", "\(home)/Library/LaunchAgents"]
        var map: [String: String] = [:]
        for directory in directories {
            for file in (try? FileManager.default.contentsOfDirectory(atPath: directory)) ?? [] where file.hasSuffix(".plist") {
                guard let plist = NSDictionary(contentsOfFile: "\(directory)/\(file)") as? [String: Any],
                      let label = plist["Label"] as? String else { continue }
                let program = (plist["Program"] as? String) ?? (plist["ProgramArguments"] as? [String])?.first
                guard let program else { continue }
                let name: String
                if let bundle = BundlePath.outermostApp(of: program) {
                    name = String((bundle as NSString).lastPathComponent.dropLast(".app".count))
                } else {
                    name = (program as NSString).lastPathComponent
                }
                map[label] = name
            }
        }
        return map
    }

    /// "com.docker.vmnetd" → "vmnetd" when nothing better is known.
    private static func readableName(_ label: String) -> String {
        let parts = label.split(separator: ".", maxSplits: 2)
        return parts.count == 3 ? String(parts[2]) : label
    }

    private static func run(_ executable: String, _ arguments: [String]) -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do { try process.run() } catch { return (-1, "") }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
