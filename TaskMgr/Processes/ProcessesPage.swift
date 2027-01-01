//
//  ProcessesPage.swift
//  TaskMgr
//
//  The Processes page: header with column totals, the scrolling grouped list, and the toolbar.
//

import SwiftUI

/// The Processes page. A thin shell that wires the store to the table header, rows, toolbar and sheets.
struct ProcessesPage: View {
    /// Owned by `RootView` so sampling (and App history recording) continues on other pages.
    let store: ProcessStore
    @State private var query = ""
    @State private var infoTarget: ProcessTarget?

    /// Called when the user chooses "Go to Details" on a row.
    var onGoToDetails: (ProcessTarget) -> Void

    init(store: ProcessStore, onGoToDetails: @escaping (ProcessTarget) -> Void = { _ in }) {
        self.store = store
        self.onGoToDetails = onGoToDetails
    }

    var body: some View {
        let rows = store.rows(matching: query)
        let totals = store.headerTotals
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let paths = text.isEmpty || Int32(text) != nil ? [] : store.groups.compactMap(\.iconPath).sorted()

        VStack(spacing: 0) {
            ProcessTableHeader(store: store, totals: totals)
            Divider()
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(rows) { row in
                        ProcessRowView(row: row, store: store,
                                       onGoToDetails: onGoToDetails,
                                       onGetInfo: { infoTarget = $0 })
                    }
                }
            }
        }
        .taskCommandBar(.processes, subtitle: tr("%@ processes", String(totals.processCount))) {
            let target = store.target(for: store.selection)
            Button { if let target { ProcessActions.confirmEnd(target) } } label: {
                Label { Text(tr("End task")) } icon: { Image(systemName: "xmark.octagon").foregroundStyle(.red) }
            }
            .disabled(target == nil)
            .keyboardShortcut(.delete, modifiers: .command)
            Button { if let target { store.toggleEfficiency(target) } } label: {
                Label { Text(tr("Efficiency mode")) } icon: { Image(systemName: "leaf").foregroundStyle(.green) }
            }
            .disabled(target == nil)
            Menu {
                Button(tr("Expand All")) { store.expandAll() }
                Button(tr("Collapse All")) { store.collapseAll() }
            } label: {
                Image(systemName: "ellipsis").frame(width: 24, height: 24)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel(tr("More options"))
        }
        .taskSearch(text: $query, prompt: tr("Search by name, publisher or PID"))
        .task(id: paths) { await store.loadPublishers(for: paths) }
        .onChange(of: query) { store.selection = nil }
        .sheet(item: $infoTarget) { ProcessInfoSheet(target: $0) }
    }
}
