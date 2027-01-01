//
//  NetworkSampler.swift
//  TaskMgr
//
//  Short, bounded network snapshots shared between Task Manager windows.
//

import Foundation
import TaskMgrCore

@MainActor
final class NetworkSampler {
    static let shared = NetworkSampler()
    private var inFlight: Task<NettopSnapshot?, Never>?
    private var latest: NettopSnapshot?
    private var nextAttempt = ContinuousClock.now
    private var retrySeconds = 8

    /// Page changes and additional windows must not start concurrent or back-to-back helpers.
    func snapshot() async -> NettopSnapshot? {
        guard !Task.isCancelled else { return nil }
        if let inFlight { return await inFlight.value }
        guard ContinuousClock.now >= nextAttempt else { return latest }

        let request = Task<NettopSnapshot?, Never> {
            await withCheckedContinuation { continuation in
                DispatchQueue.global(qos: .utility).async {
                    continuation.resume(returning: Self.readSnapshot())
                }
            }
        }
        inFlight = request
        latest = await request.value
        inFlight = nil
        if latest != nil {
            nextAttempt = .now + .seconds(2)
            retrySeconds = 8
        } else {
            nextAttempt = .now + .seconds(retrySeconds)
            retrySeconds = min(60, retrySeconds * 2)
        }
        return latest
    }

    /// Run on a worker queue. Drain stdout before waiting so a full pipe cannot block nettop.
    nonisolated private static func readSnapshot() -> NettopSnapshot? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/nettop")
        process.arguments = ["-P", "-L", "1", "-c", "-n", "-x", "-J", "bytes_in,bytes_out"]
        process.qualityOfService = .utility
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return nil
        }

        // A single snapshot normally takes a few milliseconds. Bound even a stuck helper.
        let timeout = DispatchWorkItem {
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 1, execute: timeout)
        defer { timeout.cancel() }
        let data = try? pipe.fileHandleForReading.readToEnd()
        process.waitUntilExit()
        guard process.terminationReason == .exit, process.terminationStatus == 0, let data, !data.isEmpty else { return nil }
        return NettopSnapshot(String(decoding: data, as: UTF8.self))
    }
}
