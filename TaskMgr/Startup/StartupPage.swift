//
//  StartupPage.swift
//  TaskMgr
//
//  The Startup apps page: what opens when you log in, whether it's enabled, and its impact.
//

import SwiftUI
import TaskMgrCore

/// Column geometry for the startup table. The Name column takes the remaining width.
private enum StartupColumn {
    static let developer: CGFloat = 220
    static let status: CGFloat = 120
    static let impact: CGFloat = 150
    static let type: CGFloat = 150
    static let rowHeight: CGFloat = 28
}

/// Login items and launch agents, with Disable / Enable and Show in Finder.
struct StartupPage: View {
    let store: StartupStore
    let history: AppHistoryStore
    @State private var query = ""

    var body: some View {
        let rows = store.rows(matching: query, history: history)

        VStack(spacing: 0) {
            HStack {
                Text(tr("Items that open when you log in."))
                Spacer()
                HStack(spacing: 4) {
                    Text(tr("Last restart:"))
                    Text(Self.lastRestart).bold()
                }
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
            .frame(height: 40)
            Divider()
            header
            Divider()
            if rows.isEmpty && store.loaded && !query.isEmpty {
                EmptySearchResults(query: query)
            } else if rows.isEmpty {
                ContentUnavailableView(store.loaded ? tr("No startup items") : tr("Looking for startup items…"),
                                       systemImage: "power",
                                       description: Text(store.loaded ? tr("Nothing is set to open when you log in.") : ""))
                    .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(rows, id: \.item.id) { row in rowView(row.item, impact: row.impact) }
                    }
                }
            }
            if !rows.isEmpty {
                Divider()
                Text(tr("Launch agents can be disabled here and take effect at your next login. Login items are managed in System Settings ▸ General ▸ Login Items."))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .frame(height: 30)
            }
        }
        .taskCommandBar(.startup) {
            Button { Task { await store.toggleSelected() } } label: {
                Label(store.selected?.isEnabled == false ? tr("Enable") : tr("Disable"),
                      systemImage: store.selected?.isEnabled == false ? "checkmark.circle" : "nosign")
            }
            .disabled(store.selected?.canToggle != true)
            .help(store.selected.map { $0.canToggle ? "" : tr("Login items are managed in System Settings.") } ?? "")
            Button {
                if let path = store.selected?.targetPath ?? store.selected?.plistPath { ProcessActions.reveal(path) }
            } label: { Label(tr("Show in Finder"), systemImage: "folder") }
            .disabled(store.selected == nil)
        }
        .taskSearch(text: $query, prompt: tr("Search by name or developer"))
        .task {
            while !Task.isCancelled {
                await store.refresh()
                try? await Task.sleep(for: .seconds(15))
            }
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 0) {
            headerCell(tr("Name"), key: .name, width: nil, leading: 16)
            headerCell(tr("Developer"), key: nil, width: StartupColumn.developer, leading: 8)
            headerCell(tr("Status"), key: .status, width: StartupColumn.status, leading: 8)
            headerCell(tr("Startup impact"), key: .impact, width: StartupColumn.impact, leading: 8)
            headerCell(tr("Type"), key: nil, width: StartupColumn.type, leading: 8)
        }
        .frame(height: 28)
    }

    private func headerCell(_ title: String, key: StartupSort?, width: CGFloat?, leading: CGFloat) -> some View {
        HStack(spacing: 4) {
            Text(title).font(.system(size: 12)).foregroundStyle(PerformanceStyle.caption).lineLimit(1)
            if let key, store.sortKey == key { Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold)) }
        }
        .padding(.leading, leading)
        .frame(minWidth: width ?? 0, maxWidth: width ?? .infinity, maxHeight: .infinity, alignment: .leading)
        .overlay(alignment: .trailing) { Color.primary.opacity(0.10).frame(width: 1) }
        .contentShape(Rectangle())
        .onTapGesture { if let key { store.sortKey = key } }
    }

    // MARK: Rows

    private func rowView(_ item: StartupItem, impact: StartupImpact) -> some View {
        let selected = store.selection == item.id
        let secondary: Color = selected ? .white.opacity(0.85) : .secondary
        return HStack(spacing: 0) {
            AppNameCell(name: item.name, iconPath: item.targetPath)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(item.displayDeveloper).foregroundStyle(secondary).lineLimit(1)
                .padding(.leading, 8).frame(width: StartupColumn.developer, alignment: .leading)
            Text(item.isEnabled ? tr("Enabled") : tr("Disabled")).foregroundStyle(secondary)
                .padding(.leading, 8).frame(width: StartupColumn.status, alignment: .leading)
            Text(tr(impact.label)).fontWeight(impact == .high ? .medium : .regular)
                .padding(.leading, 8).frame(width: StartupColumn.impact, alignment: .leading)
            Text(tr(item.kind.rawValue)).foregroundStyle(secondary)
                .padding(.leading, 8).frame(width: StartupColumn.type, alignment: .leading)
        }
        .font(.system(size: 13))
        .foregroundStyle(selected ? Color.white : Color.primary)
        .frame(height: StartupColumn.rowHeight)
        .background(selected ? Color.accentColor : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture { store.selection = item.id }
    }

    /// "6 Nov, 09:12", from the kernel's boot time.
    private static var lastRestart: String {
        let boot = Date().addingTimeInterval(-(Sysctl.uptime() ?? 0))
        return boot.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(AppPrefs.shared.strings.locale))
    }
}
