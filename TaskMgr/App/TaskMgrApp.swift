//
//  TaskMgrApp.swift
//  TaskMgr
//
//  App entry point: one window hosting the root navigation view, plus an optional menu bar item.
//

import SwiftUI
import AppKit

/// Decides whether closing the window quits the app, per the "Keep running in the menu bar" setting.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        AppPrefs.shared.applyAll()
        NotificationCenter.default.addObserver(self, selector: #selector(localeDidChange),
                                               name: NSLocale.currentLocaleDidChangeNotification, object: nil)
    }

    @objc private func localeDidChange() {
        AppPrefs.shared.systemLanguageDidChange()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !AppPrefs.shared.menuBarVisible
    }
}

/// A single-window app; the minimum size keeps all eight columns visible.
@main
struct TaskMgrApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var prefs = AppPrefs.shared

    var body: some Scene {
        WindowGroup(tr("Task Manager"), id: "main") {
            RootView()
                .environment(\.locale, prefs.strings.locale)
                .frame(minWidth: 1040, minHeight: 560)
        }
        .defaultSize(width: 1100, height: 700)
        .windowToolbarStyle(.unifiedCompact)

        MenuBarExtra(tr("Task Manager"), systemImage: "gauge.with.dots.needle.33percent",
                     isInserted: Binding(get: { prefs.menuBarVisible }, set: { _ in })) {
            MenuBarContent().environment(\.locale, prefs.strings.locale)
        }
    }
}

/// The menu bar item's menu: bring the window back, or quit.
private struct MenuBarContent: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button(tr("Open Task Manager")) {
            if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
                if window.isMiniaturized { window.deminiaturize(nil) }
                window.makeKeyAndOrderFront(nil)
            } else {
                openWindow(id: "main")
            }
            NSApp.activate()
        }
        Divider()
        Button(tr("Quit Task Manager")) { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}
