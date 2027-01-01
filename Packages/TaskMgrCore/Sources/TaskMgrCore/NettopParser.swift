//
//  NettopParser.swift
//  TaskMgrCore
//
//  CSV columns shared by single snapshots and delta streams.
//

import Foundation

struct NettopRow: Sendable {
    let pid: Int32
    let name: String
    let received: UInt64
    let sent: UInt64
}

struct NettopColumns: Sendable {
    let process: Int
    let incoming: Int
    let outgoing: Int

    init?(_ header: Substring) {
        let fields = Self.fields(header)
        guard let incoming = fields.firstIndex(of: "bytes_in"),
              let outgoing = fields.firstIndex(of: "bytes_out") else { return nil }
        self.incoming = incoming
        self.outgoing = outgoing
        process = fields.firstIndex(of: "") ?? 0
    }

    /// Example row with an optional leading time column and a name ending in .pid.
    func row(_ line: Substring) -> NettopRow? {
        let fields = Self.fields(line)
        guard fields.count > max(process, incoming, outgoing),
              let dot = fields[process].lastIndex(of: "."),
              let pid = Int32(fields[process][fields[process].index(after: dot)...]),
              pid > 0, let received = UInt64(fields[incoming]),
              let sent = UInt64(fields[outgoing]) else { return nil }
        return NettopRow(pid: pid, name: String(fields[process][..<dot]), received: received, sent: sent)
    }

    /// nettop uses ASCII separators. Find them as UTF-8 bytes, then borrow
    /// slices of the input so names with multibyte characters remain intact.
    private static func fields(_ line: Substring) -> [Substring] {
        let bytes = line.utf8
        var result: [Substring] = []
        result.reserveCapacity(5)
        var start = bytes.startIndex
        while true {
            let comma = bytes[start...].firstIndex(of: UInt8(ascii: ",")) ?? bytes.endIndex
            var end = comma
            while start < end && bytes[start] <= UInt8(ascii: " ") { bytes.formIndex(after: &start) }
            while end > start && bytes[bytes.index(before: end)] <= UInt8(ascii: " ") { bytes.formIndex(before: &end) }
            result.append(line[start..<end])
            if comma == bytes.endIndex { break }
            start = bytes.index(after: comma)
        }
        return result
    }
}

/// Parser for callers that supply nettop delta streams. TaskMgr uses single snapshots.
public struct NettopParser: Sendable {
    public private(set) var latest: [Int32: Double] = [:]
    public private(set) var blocksSeen = 0
    public var hasData: Bool { blocksSeen >= 3 }
    private var building: [Int32: Double] = [:]
    private var columns: NettopColumns?

    public init() {}

    public mutating func reset() { self = NettopParser() }

    public mutating func handle(_ line: String) {
        if line.contains("bytes_in"), let header = NettopColumns(line[...]) {
            blocksSeen += 1
            if hasData { latest = building }
            building = [:]
            columns = header
        } else if blocksSeen >= 2, let row = columns?.row(line[...]) {
            building[row.pid, default: 0] += Double(row.received) + Double(row.sent)
        }
    }
}
