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
                          subtitle: store.network?.standard ?? store.network.map { tr($0.connectionType) } ?? tr("No connection"),
                          stats: stats, facts: facts) {
            GraphSection(title: tr("Throughput"), maxLabel: ProcessFormat.network(top), maxValue: top,
                         series: [GraphSeries(values: store.netIn.values, device: .network),
                                  GraphSeries(values: store.netOut.values, device: .network, dashed: true)])
                .performanceTip(store.networkTitle, detail: tr("The solid line shows incoming data. The dashed line shows outgoing data."))
        }
    }

    private var stats: [[PerformanceStat]] {
        [[PerformanceStat(label: tr("Send"), value: ProcessFormat.network(store.netOut.last ?? 0),
                         marker: PerformanceDevice.network.tint, dashed: true,
                         detail: tr("Upload speed in bits per second."))],
         [PerformanceStat(label: tr("Receive"), value: ProcessFormat.network(store.netIn.last ?? 0),
                         marker: PerformanceDevice.network.tint,
                         detail: tr("Download speed in bits per second."))]]
    }

    private var facts: [PerformanceFact] {
        guard let network = store.network else { return [PerformanceFact(label: tr("Status"), value: tr("Not connected"))] }
        var facts = [PerformanceFact(label: tr("Adapter name"), value: network.interface),
                     PerformanceFact(label: tr("Network name"), value: network.networkName ?? "–"),
                     PerformanceFact(label: tr("Connection type"), value: tr(network.connectionType)),
                     PerformanceFact(label: tr("IPv4 address"), value: network.ipv4 ?? "–"),
                     PerformanceFact(label: tr("IPv6 address"), value: network.ipv6 ?? "–")]
        if let signal = network.signal { facts.append(PerformanceFact(label: tr("Signal strength"), value: "\(signal) dBm")) }
        return facts
    }
}
