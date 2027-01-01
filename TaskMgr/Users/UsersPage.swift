//
//  UsersPage.swift
//  TaskMgr
//
//  The Users page: each account and its running apps with CPU, memory, disk and network use.
//

import SwiftUI
import TaskMgrCore

/// Column geometry for the Users table. The User column takes the remaining width.
private enum UserColumn {
    static let status: CGFloat = 130
    static let cpu: CGFloat = 90
    static let memory: CGFloat = 100
    static let disk: CGFloat = 110
    static let network: CGFloat = 110
    static let rowHeight: CGFloat = 28
}

/// Accounts with processes running, grouped like Windows Task Manager's Users tab.
struct UsersPage: View {
    let store: ProcessStore
    @State private var query = ""
    @State private var expanded: Set<uid_t> = [UserEntry.consoleUID()]
    @State private var selection: String?
    @State private var sortKey: SortKey = .cpu

    var body: some View {
        let users = UserEntry.build(from: store.groups)
        let totals = store.headerTotals

        VStack(spacing: 0) {
            header(totals)
            Divider()
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(users) { user in
                        let groups = isOpen(user) ? visibleGroups(of: user) : []
                        if query.isEmpty || !groups.isEmpty {
                            userRow(user)
                            ForEach(groups) { group in groupRow(group, of: user) }
                        }
                    }
                }
            }
        }
        .taskCommandBar(.users, subtitle: tr(users.count == 1 ? "%@ user" : "%@ users", String(users.count))) {
            let target = selectedTarget(in: users)
            Button { if let target { ProcessActions.confirmEnd(target) } } label: {
                Label { Text(tr("End task")) } icon: { Image(systemName: "xmark.octagon").foregroundStyle(.red) }
            }
            .disabled(target == nil)
            Button { UserSwitching.switchUser() } label: { Label(tr("Switch user…"), systemImage: "person.2.circle") }
        }
        .onChange(of: query) { selection = nil }
        .taskSearch(text: $query, prompt: tr("Search by user, app name or PID"))
    }

    // MARK: Header

    private func header(_ totals: HeaderTotals) -> some View {
        HStack(spacing: 0) {
            ResourceHeaderCell(title: tr("User"), leading: 16, key: .name, sortKey: $sortKey)
            ResourceHeaderCell(title: tr("Status"), width: UserColumn.status, sortKey: $sortKey)
            ResourceHeaderCell(title: "CPU", total: ProcessFormat.percent(totals.cpu),
                               width: UserColumn.cpu, key: .cpu, sortKey: $sortKey)
            ResourceHeaderCell(title: tr("Memory"), total: ProcessFormat.percent(totals.memoryPercent),
                               width: UserColumn.memory, key: .memory, sortKey: $sortKey)
            ResourceHeaderCell(title: tr("Disk"), total: ProcessFormat.disk(totals.disk, suffix: tr("/s")),
                               width: UserColumn.disk, key: .disk, sortKey: $sortKey)
            ResourceHeaderCell(title: tr("Network"), total: totals.network.map(ProcessFormat.network) ?? "–",
                               width: UserColumn.network, key: .network, sortKey: $sortKey)
        }
    }

    // MARK: Rows

    private func userRow(_ user: UserEntry) -> some View {
        let id = "user:\(user.id)"
        let selected = selection == id
        return HStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: isOpen(user) ? "chevron.down" : "chevron.right")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Color.secondary)
                    .frame(width: 10)
                UserAvatar(uid: user.id)
                let count = tr("%@ processes", String(user.processCount))
                Text("\(user.name) (\(count))").fontWeight(.semibold).lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.leading, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: UserColumn.rowHeight)
            .overlay(alignment: .trailing) { Color.primary.opacity(0.08).frame(width: 1) }

            Text(user.status).foregroundStyle(Color.secondary)
                .padding(.leading, 8).frame(width: UserColumn.status, alignment: .leading)
            metricCells(cpu: user.cpu, memory: user.memory, disk: user.disk,
                        network: store.network(user.groups.flatMap { $0.processes.map(\.pid) }))
        }
        .font(.system(size: 13))
        .foregroundStyle(Color.primary)
        .frame(height: UserColumn.rowHeight)
        .resourceRow(selected: selected)
        .onTapGesture {
            selection = id
            if expanded.contains(user.id) { expanded.remove(user.id) } else { expanded.insert(user.id) }
        }
    }

    private func groupRow(_ group: ProcessGroup, of user: UserEntry) -> some View {
        let id = rowID(group, user)
        let selected = selection == id
        let count = group.processes.count
        return HStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(nsImage: IconCache.shared.icon(for: group.iconPath)).resizable().frame(width: 16, height: 16)
                Text(count > 1 ? "\(group.name) (\(count))" : group.name).lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.leading, 52)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: UserColumn.rowHeight)
            .overlay(alignment: .trailing) { Color.primary.opacity(0.08).frame(width: 1) }

            Color.clear.frame(width: UserColumn.status)
            metricCells(cpu: group.cpu, memory: group.memory, disk: group.disk,
                        network: store.network(group.processes.map(\.pid)))
        }
        .font(.system(size: 13))
        .foregroundStyle(Color.primary)
        .frame(height: UserColumn.rowHeight)
        .resourceRow(selected: selected)
        .onTapGesture { selection = id }
    }

    @ViewBuilder
    private func metricCells(cpu: Double, memory: UInt64, disk: Double, network: Double) -> some View {
        ResourceCell(text: ProcessFormat.rowPercent(cpu), width: UserColumn.cpu, tier: Heat.tier(cpu, Heat.cpu))
        ResourceCell(text: ProcessFormat.memory(memory, asPercent: false, installed: store.physicalMemory),
                     width: UserColumn.memory, tier: Heat.tier(Double(memory) / 1e6, Heat.memoryMB))
        ResourceCell(text: ProcessFormat.disk(disk, suffix: tr("/s")), width: UserColumn.disk, tier: Heat.tier(disk / 1e6, Heat.diskMBps))
        ResourceCell(text: store.networkReady ? ProcessFormat.network(network) : "–", width: UserColumn.network,
                     tier: Heat.tier(network * 8 / 1e6, Heat.networkMbps), dim: !store.networkReady)
    }

    // MARK: Helpers

    /// A user's groups, filtered by the search text and sorted by the active column.
    private func visibleGroups(of user: UserEntry) -> [ProcessGroup] {
        let text = query.trimmingCharacters(in: .whitespaces)
        let matchesUser = text.isEmpty || user.name.localizedCaseInsensitiveContains(text)
        let groups = user.groups.filter { group in
            matchesUser || group.name.localizedCaseInsensitiveContains(text) || group.processes.contains {
                String($0.pid) == text || $0.name.localizedCaseInsensitiveContains(text)
            }
        }
        switch sortKey {
        case .name: return groups.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        case .memory: return groups.sorted { $0.memory > $1.memory }
        case .disk: return groups.sorted { $0.disk > $1.disk }
        case .network: return groups.sorted { store.network($0.processes.map(\.pid)) > store.network($1.processes.map(\.pid)) }
        default: return groups.sorted { $0.cpu > $1.cpu }
        }
    }

    private func isOpen(_ user: UserEntry) -> Bool { !query.isEmpty || expanded.contains(user.id) }

    private func rowID(_ group: ProcessGroup, _ user: UserEntry) -> String { "group:\(user.id):\(group.id)" }

    /// The app row that's selected, as something End task can act on. User rows can't be ended.
    private func selectedTarget(in users: [UserEntry]) -> ProcessTarget? {
        guard let selection else { return nil }
        for user in users {
            for group in user.groups where rowID(group, user) == selection {
                let main = group.processes.max { $0.memoryBytes < $1.memoryBytes }?.pid
                return ProcessTarget(title: group.name, pids: group.processes.map(\.pid),
                                     appBundlePath: group.category == .apps ? group.id : nil,
                                     revealPath: group.iconPath, primaryPid: main)
            }
        }
        return nil
    }
}
