//
//  StartupStore.swift
//  TaskMgr
//
//  Observable state behind the Startup apps page.
//

import SwiftUI
import TaskMgrCore

/// Columns the table can be sorted by.
enum StartupSort { case name, status, impact }

/// Owns the startup item list, the selection, and enable / disable.
@Observable
final class StartupStore {
    private(set) var items: [StartupItem] = []
    private(set) var loaded = false
    var selection: String?
    var sortKey: StartupSort = .impact

    /// Rescans in the background; cheap enough to call every few seconds while the page is open.
    func refresh() async {
        let found = await Task.detached { StartupScanner.scan() }.value
        if found != items { items = found }
        loaded = true
    }

    var selected: StartupItem? { items.first { $0.id == selection } }

    /// Turns the selected launch agent on or off for the next login.
    func toggleSelected() async {
        guard let item = selected, let label = item.label else { return }
        let enable = !item.isEnabled
        let strings = AppPrefs.shared.strings
        let error = await Task.detached { StartupScanner.setEnabled(enable, label: label, strings: strings) }.value
        if let error {
            ProcessActions.showError(tr(enable ? "Couldn’t enable %@" : "Couldn’t disable %@", item.name), error)
        }
        await refresh()
    }

    // MARK: Display

    /// Estimates impact from what App history has recorded for the item: average CPU cores busy while it ran.
    /// Task Manager can't see the real login, so this is the item's ongoing weight, not its boot-time cost.
    func impact(of item: StartupItem, history: AppHistoryStore) -> StartupImpact {
        guard let id = item.processGroupID, let usage = history.apps[id] else { return .notMeasured }
        return StartupImpact.measure(cpuSeconds: usage.cpuSeconds, runningSeconds: usage.runningSeconds)
    }

    func rows(matching query: String, history: AppHistoryStore) -> [(item: StartupItem, impact: StartupImpact)] {
        let text = query.trimmingCharacters(in: .whitespaces)
        let rows = items
            .filter { text.isEmpty || $0.name.localizedCaseInsensitiveContains(text) || $0.displayDeveloper.localizedCaseInsensitiveContains(text) }
            .map { (item: $0, impact: impact(of: $0, history: history)) }
        switch sortKey {
        case .name: return rows.sorted { $0.item.name.localizedStandardCompare($1.item.name) == .orderedAscending }
        case .status: return rows.sorted { $0.item.isEnabled && !$1.item.isEnabled }
        case .impact: return rows.sorted { $0.impact != $1.impact ? $0.impact > $1.impact
                                            : $0.item.name.localizedStandardCompare($1.item.name) == .orderedAscending }
        }
    }
}
