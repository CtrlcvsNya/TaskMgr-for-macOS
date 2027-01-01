//
//  ProcessRowView.swift
//  TaskMgr
//
//  One 28-point row of the Processes list: name, status, and resource usage.
//

import SwiftUI
import TaskMgrCore

/// Renders a single `ProcessRow`. Selection and expansion live in the store; this view only displays them.
struct ProcessRowView: View {
    let row: ProcessRow
    @Bindable var store: ProcessStore
    let onGoToDetails: (ProcessTarget) -> Void
    let onGetInfo: (ProcessTarget) -> Void

    private var selected: Bool { store.selection == row.id }

    var body: some View {
        HStack(spacing: 0) {
            nameCell
            statusCell
            if let metrics = row.metrics {
                metricCells(metrics)
            } else {
                Color.clear.frame(width: ProcessColumn.metricsWidth)
            }
        }
        .font(.system(size: 13))
        .frame(height: ProcessColumn.rowHeight)
        .resourceRow(selected: selected)
        .onTapGesture {
            store.selection = row.id
            if row.kind == .category { store.toggle(row.id) }
        }
        .contextMenu { contextMenuItems }
    }

    // MARK: Name and status

    private var nameCell: some View {
        HStack(spacing: 6) {
            Group {
                if row.expandable {
                    Image(systemName: row.expanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Color.secondary)
                } else {
                    Color.clear
                }
            }
            .frame(width: 10)
            .contentShape(Rectangle())
            .onTapGesture { if row.expandable { store.toggle(row.id) } }

            if row.kind != .category {
                Image(nsImage: IconCache.shared.icon(for: row.iconPath))
                    .resizable().frame(width: 16, height: 16)
            }
            Text(row.title)
                .font(.system(size: row.kind == .category ? 15 : 13))
                .foregroundStyle(row.kind == .category ? Color(light: 0x0067c0, dark: 0x60cdff) : Color.primary)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.leading, row.kind == .child ? 36 : 14)
        .padding(.trailing, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: ProcessColumn.rowHeight)
        .overlay(alignment: .trailing) { Color.primary.opacity(0.08).frame(width: 1) }
    }

    /// "Not responding" takes priority over "Efficiency".
    private var statusCell: some View {
        HStack(spacing: 4) {
            if row.unresponsive {
                Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 9))
                    .foregroundStyle(Color.red)
                Text(tr("Not responding")).font(.system(size: 12))
                    .foregroundStyle(Color.red)
            } else if row.efficient {
                Image(systemName: "leaf.fill").font(.system(size: 9))
                    .foregroundStyle(Color.green)
                Text(tr("Efficiency")).font(.system(size: 12))
                    .foregroundStyle(Color.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.leading, 8)
        .frame(width: ProcessColumn.status)
    }

    // MARK: Metrics

    @ViewBuilder
    private func metricCells(_ m: ProcessRow.Metrics) -> some View {
        ResourceCell(text: ProcessFormat.rowPercent(m.cpu), width: ProcessColumn.cpu,
                     tier: Heat.tier(m.cpu, Heat.cpu))
        ResourceCell(text: ProcessFormat.memory(m.memory, asPercent: store.memoryAsPercent, installed: store.physicalMemory),
                     width: ProcessColumn.memory, tier: Heat.tier(Double(m.memory) / 1e6, Heat.memoryMB))
        if AppPrefs.shared.isVisible(.disk) {
            ResourceCell(text: ProcessFormat.disk(m.disk, suffix: tr("/s")), width: ProcessColumn.disk,
                         tier: Heat.tier(m.disk / 1e6, Heat.diskMBps))
        }
        if AppPrefs.shared.isVisible(.network) {
            ResourceCell(text: store.networkReady ? ProcessFormat.network(m.network) : "–", width: ProcessColumn.network,
                         tier: Heat.tier(m.network * 8 / 1e6, Heat.networkMbps), dim: !store.networkReady)
        }
        if AppPrefs.shared.isVisible(.gpu) {
            ResourceCell(text: store.gpuReady ? ProcessFormat.rowPercent(m.gpu) : "–", width: ProcessColumn.gpu,
                         tier: Heat.tier(m.gpu, Heat.gpu), dim: !store.gpuReady)
        }
        if AppPrefs.shared.isVisible(.energy) {
            let level = store.energyReady ? ProcessFormat.energyLevel(watts: m.watts) : 0
            ResourceCell(text: store.energyReady ? tr(ProcessFormat.energyLabels[level]) : "–", width: ProcessColumn.energy,
                         tier: level, dim: !store.energyReady, alignment: .leading)
        }
    }
}
