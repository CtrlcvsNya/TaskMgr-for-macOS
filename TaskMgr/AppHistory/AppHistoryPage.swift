//
//  AppHistoryPage.swift
//  TaskMgr
//
//  Usage recorded while Task Manager runs, with a heat map for cumulative resource use.
//

import SwiftUI
import TaskMgrCore

private enum HistoryColumn {
    static let name: CGFloat = 228
    static let cpuTime: CGFloat = 106
    static let network: CGFloat = 106
    static let disk: CGFloat = 110
    static let energy: CGFloat = 120
}

struct AppHistoryPage: View {
    let store: AppHistoryStore
    @State private var query = ""
    @State private var confirmDelete = false
    @State private var selection: AppUsage.ID?

    var body: some View {
        let rows = store.rows(matching: query)

        VStack(spacing: 0) {
            usageSummary
            header
            Divider()
            if rows.isEmpty && !query.isEmpty {
                EmptySearchResults(query: query)
            } else if rows.isEmpty {
                ContentUnavailableView(tr("No usage recorded yet"), systemImage: "clock.arrow.circlepath",
                                       description: Text(tr("Leave Task Manager running to record CPU, network and disk usage.")))
                    .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(rows) { usage in row(usage) }
                    }
                }
            }
        }
        .taskCommandBar(.appHistory) {
            Menu {
                Picker(tr("Show"), selection: Bindable(store).scope) {
                    ForEach(AppHistoryScope.allCases) { Text(tr($0.rawValue)).tag($0) }
                }
                .pickerStyle(.inline)
            } label: {
                Image(systemName: "ellipsis").frame(width: 24, height: 24)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel(tr("History options"))
            .help(tr("Show apps or all processes"))
        }
        .taskSearch(text: $query, prompt: tr("Search by app or process name"))
    }

    private var usageSummary: some View {
        VStack(alignment: .leading, spacing: 3) {
            let date = store.since.formatted(.dateTime.year().month(.twoDigits).day(.twoDigits).locale(AppPrefs.shared.strings.locale))
            let scope = store.scope == .apps ? tr("apps") : tr("all processes")
            Text(tr("Resource usage for %@ since %@, recorded while Task Manager is running.", scope, date))
            Button(tr("Delete usage history")) { confirmDelete = true }
                .buttonStyle(.plain)
                .foregroundStyle(Color(light: 0x0067c0, dark: 0x60cdff))
                .confirmationDialog(tr("Delete usage history?"), isPresented: $confirmDelete) {
                    Button(tr("Delete"), role: .destructive) {
                        selection = nil
                        store.deleteHistory()
                    }
                    Button(tr("Cancel"), role: .cancel) {}
                } message: {
                    Text(tr("Task Manager will forget what every app has used so far and start counting again from now."))
                }
        }
        .font(.system(size: 13))
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var header: some View {
        HStack(spacing: 0) {
            headerCell(tr("Name"), key: .name, width: HistoryColumn.name)
            headerCell(tr("CPU time"), key: .cpuTime, width: HistoryColumn.cpuTime)
            headerCell(tr("Network"), key: .network, width: HistoryColumn.network)
            headerCell(tr("Disk written"), key: .diskWritten, width: HistoryColumn.disk)
            headerCell(tr("Energy impact"), key: .energy, width: HistoryColumn.energy)
            Spacer(minLength: 0)
        }
    }

    private func headerCell(_ title: String, key: AppHistorySort, width: CGFloat) -> some View {
        Text(title)
            .font(.system(size: 12))
            .foregroundStyle(PerformanceStyle.caption)
            .padding(.leading, key == .name ? 16 : 8)
            .padding(.trailing, 8)
            .padding(.bottom, 5)
            .frame(width: width, height: 34, alignment: key == .name ? .bottomLeading : .bottomTrailing)
            .overlay(alignment: .top) {
                if store.sortKey == key {
                    Image(systemName: store.ascending ? "chevron.up" : "chevron.down")
                        .font(.system(size: 8, weight: .semibold)).foregroundStyle(.secondary).padding(.top, 2)
                }
            }
            .overlay(alignment: .trailing) { Color.primary.opacity(0.10).frame(width: 1) }
            .contentShape(Rectangle())
            .onTapGesture {
                if store.sortKey == key {
                    store.ascending.toggle()
                } else {
                    store.sortKey = key
                    store.ascending = key == .name
                }
            }
    }

    private func row(_ usage: AppUsage) -> some View {
        let level = ProcessFormat.energyLevel(watts: usage.averageWatts)
        return HStack(spacing: 0) {
            AppNameCell(name: usage.name, iconPath: usage.iconPath)
                .frame(width: HistoryColumn.name, alignment: .leading)

            ResourceCell(text: Self.clock(usage.cpuSeconds), width: HistoryColumn.cpuTime,
                         tier: Heat.tier(usage.cpuSeconds, Heat.cpuSeconds))
            ResourceCell(text: Self.size(usage.networkBytes), width: HistoryColumn.network,
                         tier: Heat.tier(usage.networkBytes / 1e6, Heat.transferMB))
            ResourceCell(text: Self.size(usage.diskWrittenBytes), width: HistoryColumn.disk,
                         tier: Heat.tier(usage.diskWrittenBytes / 1e6, Heat.transferMB))
            ResourceCell(text: tr(ProcessFormat.energyLabels[level]), width: HistoryColumn.energy, tier: level)
            Spacer(minLength: 0)
        }
        .font(.system(size: 13))
        .resourceRow(selected: selection == usage.id)
        .onTapGesture { selection = usage.id }
    }

    private static func size(_ bytes: Double) -> String {
        if bytes < 50_000 { return "0 MB" }
        return bytes >= 1e9 ? String(format: "%.1f GB", bytes / 1e9) : String(format: "%.1f MB", bytes / 1e6)
    }

    private static func clock(_ seconds: Double) -> String {
        let total = Int(seconds)
        return String(format: "%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60)
    }
}
