//
//  ProcessTableHeader.swift
//  TaskMgr
//
//  Machine-wide totals above each resource name.
//

import SwiftUI
import TaskMgrCore

struct ProcessTableHeader: View {
    @Bindable var store: ProcessStore
    let totals: HeaderTotals

    private var gpuTotal: Double {
        store.gpuDevice ?? min(100, store.gpuPct.values.reduce(0, +))
    }

    var body: some View {
        HStack(spacing: 0) {
            ResourceHeaderCell(title: tr("Name"), leading: 16, key: .name, sortKey: $store.sortKey)
            ResourceHeaderCell(title: tr("Status"), width: ProcessColumn.status, sortKey: $store.sortKey)
            ResourceHeaderCell(title: "CPU", total: ProcessFormat.percent(totals.cpu),
                               width: ProcessColumn.cpu, key: .cpu, sortKey: $store.sortKey)
            ResourceHeaderCell(title: tr("Memory"), total: ProcessFormat.percent(totals.memoryPercent),
                               width: ProcessColumn.memory, key: .memory, sortKey: $store.sortKey)
            if AppPrefs.shared.isVisible(.disk) {
                ResourceHeaderCell(title: tr("Disk"), total: ProcessFormat.disk(totals.disk, suffix: tr("/s")),
                                   width: ProcessColumn.disk, key: .disk, sortKey: $store.sortKey)
            }
            if AppPrefs.shared.isVisible(.network) {
                ResourceHeaderCell(title: tr("Network"), total: totals.network.map(ProcessFormat.network) ?? "–",
                                   width: ProcessColumn.network, key: .network, sortKey: $store.sortKey)
            }
            if AppPrefs.shared.isVisible(.gpu) {
                ResourceHeaderCell(title: "GPU", total: store.gpuReady ? ProcessFormat.percent(gpuTotal) : "–",
                                   width: ProcessColumn.gpu, key: .gpu, sortKey: $store.sortKey)
            }
            if AppPrefs.shared.isVisible(.energy) {
                ResourceHeaderCell(title: tr("Energy impact"), width: ProcessColumn.energy, key: .energy, sortKey: $store.sortKey)
            }
        }
    }
}

struct ResourceHeaderCell: View {
    let title: String
    var total: String?
    var width: CGFloat?
    var leading: CGFloat = 8
    var key: SortKey?
    @Binding var sortKey: SortKey
    @State private var hovering = false

    var body: some View {
        let active = key == sortKey
        let trailing = total != nil
        VStack(alignment: trailing ? .trailing : .leading, spacing: 2) {
            if let total {
                Text(total).font(.system(size: 17)).monospacedDigit().minimumScaleFactor(0.65)
                    .foregroundStyle(total == "–" ? Color.secondary : Color.primary)
                    .padding(.leading, active ? 11 : 0)
            }
            Text(title).font(.system(size: 12)).foregroundStyle(PerformanceStyle.caption)
                .minimumScaleFactor(0.85)
        }
        .lineLimit(1)
        .padding(.leading, leading)
        .padding(.trailing, trailing ? 8 : 3)
        .padding(.bottom, 6)
        .frame(minWidth: width ?? 0, maxWidth: width ?? .infinity,
               minHeight: ProcessColumn.headerHeight, maxHeight: ProcessColumn.headerHeight,
               alignment: trailing ? .bottomTrailing : .bottomLeading)
        .overlay(alignment: .topLeading) {
            if active {
                Image(systemName: key == .name ? "chevron.up" : "chevron.down")
                    .font(.system(size: 8, weight: .semibold)).foregroundStyle(.secondary).padding(6)
            }
        }
        .overlay(alignment: .trailing) { Color.primary.opacity(0.10).frame(width: 1) }
        .background(Color.primary.opacity(hovering ? 0.055 : active ? 0.035 : 0))
        .contentShape(Rectangle())
        .onHover { hovering = key != nil && $0 }
        .onTapGesture { if let key { sortKey = key } }
    }
}
