//
//  NettopSnapshot.swift
//  TaskMgrCore
//
//  Cumulative counters from a single nettop invocation.
//

import Foundation

/// A single CSV block, captured without nettop's delta or continuous mode.
public struct NettopSnapshot: Sendable {
    public let timestamp: Date
    private let counters: [Int32: NettopRow]

    public init?(_ text: String, at timestamp: Date = Date()) {
        var lines = text.split(whereSeparator: \.isNewline).makeIterator()
        guard let header = lines.next(), let columns = NettopColumns(header) else { return nil }
        var rows: [Int32: NettopRow] = [:]
        while let line = lines.next() {
            guard let row = columns.row(line) else { continue }
            rows[row.pid] = row
        }
        self.timestamp = timestamp
        self.counters = rows
    }

    public struct Change: Sendable {
        public let bytes: [Int32: Double]
        public let seconds: TimeInterval
        public var rates: [Int32: Double] { bytes.mapValues { $0 / seconds } }
    }

    /// Ignore new processes, recycled PIDs and counters lost when sockets close.
    /// After sleep or a clock change the current reading becomes a new baseline.
    public func change(since previous: NettopSnapshot) -> Change? {
        let elapsed = timestamp.timeIntervalSince(previous.timestamp)
        guard elapsed > 0, elapsed <= 20 else { return nil }
        var bytes: [Int32: Double] = [:]
        for (pid, row) in counters {
            guard let old = previous.counters[pid], old.name == row.name else { continue }
            let received = row.received >= old.received ? row.received - old.received : 0
            let sent = row.sent >= old.sent ? row.sent - old.sent : 0
            if sent > 0 || received > 0 { bytes[pid] = Double(received) + Double(sent) }
        }
        return Change(bytes: bytes, seconds: elapsed)
    }
}
