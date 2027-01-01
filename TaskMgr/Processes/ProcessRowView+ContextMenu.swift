//
//  ProcessRowView+ContextMenu.swift
//  TaskMgr
//
//  The right-click menu for a row, mirroring the design: Expand, End Task, Efficiency Mode, Resource Values, …
//

import SwiftUI

extension ProcessRowView {

    /// Menu items for the row; resolves the row to a `ProcessTarget` first.
    @ViewBuilder
    var contextMenuItems: some View {
        if row.expandable {
            Button(row.expanded ? tr("Collapse") : tr("Expand")) { store.toggle(row.id) }
        }

        if row.kind != .category, let target = store.target(for: row.id) {
            if row.expandable { Divider() }
            Button(tr("End Task")) { ProcessActions.confirmEnd(target) }
            Button(tr("Force Quit")) { ProcessActions.confirmEnd(target, force: true) }
                .keyboardShortcut(.escape, modifiers: [.command, .option])
            Button(store.isEfficient(target) ? tr("Turn Off Efficiency Mode") : tr("Efficiency Mode")) {
                store.toggleEfficiency(target)
            }

            Menu(tr("Resource Values")) {
                Menu(tr("Memory")) {
                    Picker(tr("Memory"), selection: $store.memoryAsPercent) {
                        Text(tr("Values")).tag(false)
                        Text(tr("Percents")).tag(true)
                    }
                    .pickerStyle(.inline)
                }
            }
            Button(tr("Sample Process…")) { ProcessActions.sampleProcess(target) }

            Divider()
            if let path = target.revealPath, !path.isEmpty {
                Button(tr("Reveal in Finder")) { ProcessActions.reveal(path) }
            }
            Button(tr("Search Online")) { ProcessActions.searchOnline(target.title) }

            Divider()
            Button(tr("Go to Details")) { onGoToDetails(target) }
            Button(tr("Get Info")) { onGetInfo(target) }
                .keyboardShortcut("i", modifiers: .command)
        }
    }
}
