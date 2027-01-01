//
//  NetworkSampler.swift
//  TaskMgr
//
//  Per-process network throughput from a long-lived `nettop` child process.
//

import Foundation
import TaskMgrCore

/// Per-process network throughput, read from one long-lived `nettop` process.
///
/// `nettop -P -d -L 0 -s 1` prints one CSV block per second with the bytes each process moved
/// during that second. We parse the stream on a background thread and keep the latest block.
nonisolated final class NetworkSampler: @unchecked Sendable {
    private let lock = NSLock()
    private var process: Process?
    private var pending = Data()
    private var parser = NettopParser()

    func start() {
        lock.lock(); defer { lock.unlock() }
        guard process == nil else { return }

        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/nettop")
        p.arguments = ["-P", "-d", "-L", "0", "-s", "1", "-n", "-x", "-J", "bytes_in,bytes_out"]
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = FileHandle.nullDevice
        p.standardInput = FileHandle.nullDevice
        pipe.fileHandleForReading.readabilityHandler = { [weak self, weak p] handle in
            let data = handle.availableData
            if data.isEmpty { handle.readabilityHandler = nil; return }
            if let p { self?.consume(data, from: p) }
        }
        do {
            try p.run()
            process = p
        } catch {
            pipe.fileHandleForReading.readabilityHandler = nil
        }
    }

    func stop() {
        lock.lock(); defer { lock.unlock() }
        if let process, process.isRunning { process.terminate() }
        process = nil
        pending.removeAll()
        parser.reset()
    }

    /// True once at least one complete, non-baseline sample has arrived.
    var hasData: Bool {
        lock.lock(); defer { lock.unlock() }
        return parser.hasData
    }

    /// Bytes per second by pid, from the most recent sample.
    func rates() -> [Int32: Double] {
        lock.lock(); defer { lock.unlock() }
        return parser.latest
    }

    // MARK: Parsing

    /// Keep incomplete UTF-8 sequences across pipe reads and discard late output
    /// from a previous helper after a stop/start.
    private func consume(_ chunk: Data, from source: Process) {
        lock.lock()
        defer { lock.unlock() }
        guard source === process else { return }
        pending.append(chunk)
        var start = pending.startIndex
        while let end = pending[start...].firstIndex(of: 10) {
            parser.handle(String(decoding: pending[start..<end], as: UTF8.self))
            start = pending.index(after: end)
        }
        pending.removeSubrange(..<start)
    }
}
