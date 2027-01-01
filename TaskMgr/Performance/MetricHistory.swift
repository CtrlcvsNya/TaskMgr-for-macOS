//
//  MetricHistory.swift
//  TaskMgr
//
//  A fixed-length rolling window of readings.
//

import Foundation

/// The last 60 readings of one metric, oldest first.
struct MetricHistory {
    /// Number of samples shown at the selected refresh speed.
    static let capacity = 60

    private(set) var values: [Double] = []

    /// The most recent reading.
    var last: Double? { values.last }

    /// The largest reading in the window, or 0 when empty.
    var peak: Double { values.max() ?? 0 }

    /// Adds a reading, dropping the oldest once the window is full.
    mutating func append(_ value: Double) {
        values.append(value)
        if values.count > Self.capacity { values.removeFirst(values.count - Self.capacity) }
    }
}

/// Two traces on a common percentage scale for one logical processor.
struct ProcessorHistory {
    var total = MetricHistory()
    var system = MetricHistory()
}

/// The graphs and latest reading for one physical disk.
struct DiskHistory {
    var active = MetricHistory()   // %
    var read = MetricHistory()     // bytes per second
    var write = MetricHistory()
    var latest: DiskSample?

    mutating func append(_ sample: DiskSample) {
        active.append(sample.active)
        read.append(sample.read)
        write.append(sample.write)
        latest = sample
    }
}
