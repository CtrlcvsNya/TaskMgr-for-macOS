//
//  RootView.swift
//  TaskMgr
//
//  The window's root: sidebar navigation on the left, the selected page on the right.
//

import SwiftUI
import AppKit
import Combine

/// Sidebar (Processes … Services, then Settings) plus the detail page for the current selection.
struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var appIsActive = false
    @State private var selection: Page = AppPrefs.shared.startPage
    /// Lives here so the graphs keep their history while another page is showing.
    @State private var performance = PerformanceStore()
    /// Also lives here: sampling must keep running on every page so App history can record.
    @State private var processes = ProcessStore()
    @State private var detailsFocus: Int32?
    @State private var history = AppHistoryStore()
    @State private var startup = StartupStore()
    @State private var services = ServicesStore()

    var body: some View {
        HStack(spacing: 0) {
            TaskNavigation(selection: $selection)
            page
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(PerformanceStyle.background)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 8))
                .overlay(UnevenRoundedRectangle(topLeadingRadius: 8)
                    .strokeBorder(Color.primary.opacity(0.09)).allowsHitTesting(false))
        }
        .background(Color(light: 0xf3f3f3, dark: 0x202020))
        .navigationTitle(tr("Task Manager"))
        // Keep the window toolbar in place when the selected page has no search field.
        .toolbar {
            ToolbarItem(placement: .automatic) { Spacer() }
        }
        .onAppear {
            AppPrefs.shared.applyAll()
            appIsActive = NSApp.isActive
        }
        // A macOS scene can remain active while a different app has focus.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            appIsActive = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
            appIsActive = false
        }
        .task { await performance.run() }
        .task { await processes.run() }
        .task(id: networkInterval) {
            await processes.runNetwork(every: networkInterval, history: history)
        }
        .task { await history.run(from: processes) }
    }

    /// The system-wide performance graph uses separate interface counters.
    private var networkInterval: TimeInterval? {
        let prefs = AppPrefs.shared
        guard prefs.perProcessNetwork, let seconds = prefs.refresh.seconds else { return nil }
        let visible = selection == .users || (selection == .processes && prefs.isVisible(.network))
        return visible && appIsActive && scenePhase == .active ? max(2, seconds) : 8
    }

    @ViewBuilder
    private var page: some View {
        switch selection {
        case .processes: ProcessesPage(store: processes, onGoToDetails: { detailsFocus = $0.primaryPid; selection = .details })
        case .appHistory: AppHistoryPage(store: history)
        case .details: DetailsPage(store: processes, focusPid: $detailsFocus)
        case .services: ServicesPage(store: services)
        case .users: UsersPage(store: processes)
        case .startup: StartupPage(store: startup, history: history)
        case .performance: PerformancePage(store: performance)
        case .settings: SettingsPage(history: history)
        }
    }
}
