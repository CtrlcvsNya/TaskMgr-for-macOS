//
//  NetworkDetail.swift
//  TaskMgr
//
//  The Network page: throughput graph and the primary adapter's addresses and Wi-Fi details.
//

import SwiftUI
import TaskMgrCore

/// Network detail panel.
struct NetworkDetail: View {
    let store: PerformanceStore

    var body: some View {
        let peak = max(store.netIn.peak, store.netOut.peak)
        let top = PerformanceFormat.networkMax(peak)
        PerformanceDetail(title: store.networkTitle,
                          subtitle: store.network?.standard ?? store.network?.connectionType ?? "No connection",
                          stats: stats, facts: facts) {
            GraphSection(title: "Throughput", maxLabel: ProcessFormat.network(top), maxValue: top,
                         series: [GraphSeries(values: store.netIn.values, device: .network),
                                  GraphSeries(values: store.netOut.values, device: .network, dashed: true)])
                .performanceTip(store.networkTitle, detail: "The solid line shows incoming data. The dashed line shows outgoing data.")
        }
    }

    private var stats: [[PerformanceStat]] {
        [[PerformanceStat(label: "Send", value: ProcessFormat.network(store.netOut.last ?? 0),
                         marker: PerformanceDevice.network.tint, dashed: true,
                         detail: "Upload speed in bits per second.")],
         [PerformanceStat(label: "Receive", value: ProcessFormat.network(store.netIn.last ?? 0),
                         marker: PerformanceDevice.network.tint,
                         detail: "Download speed in bits per second.")]]
    }

    private var facts: [PerformanceFact] {
        guard let network = store.network else { return [PerformanceFact(label: "Status", value: "Not connected")] }
        var facts = [PerformanceFact(label: "Adapter name", value: network.interface),
                     PerformanceFact(label: "Network name", value: network.networkName ?? "–"),
                     PerformanceFact(label: "Connection type", value: network.connectionType),
                     PerformanceFact(label: "IPv4 address", value: network.ipv4 ?? "–"),
                     PerformanceFact(label: "IPv6 address", value: network.ipv6 ?? "–")]
        if let signal = network.signal { facts.append(PerformanceFact(label: "Signal strength", value: "\(signal) dBm")) }
        return facts
    }
}
