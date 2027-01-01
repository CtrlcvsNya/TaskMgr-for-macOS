//
//  SettingsPage.swift
//  TaskMgr
//
//  The Settings page.
//

import SwiftUI
import TaskMgrCore

/// Preferences, saved as you change them.
struct SettingsPage: View {
    let history: AppHistoryStore
    @State private var prefs = AppPrefs.shared
    @State private var showColumns = false
    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String

    var body: some View {
        Form {
            Section(tr("Default start page")) {
                Picker(tr("Open Task Manager to"), selection: $prefs.startPage) {
                    ForEach(Page.allCases.filter { $0 != .settings }) { Text($0.title).tag($0) }
                }
            }

            Section(tr("Appearance")) {
                Picker(tr("Language"), selection: $prefs.language) {
                    Text(tr("Follow system")).tag(AppLanguage.system)
                    Text(verbatim: "English").tag(AppLanguage.english)
                    Text(verbatim: "简体中文").tag(AppLanguage.simplifiedChinese)
                    Text(verbatim: "繁體中文").tag(AppLanguage.traditionalChinese)
                }
                Picker(tr("Theme"), selection: $prefs.theme) {
                    ForEach(ThemeChoice.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
            }

            Section(tr("Window management")) {
                Toggle(tr("Float above other windows"), isOn: $prefs.floatAbove)
                Toggle(tr("Show Task Manager in the Dock"), isOn: $prefs.showInDock)
                Toggle(tr("Keep running in the menu bar when the window is closed"),
                       isOn: Binding(get: { prefs.menuBarVisible }, set: { prefs.keepInMenuBar = $0 }))
                    .disabled(!prefs.showInDock)
            }

            Section(tr("Real-time update speed")) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(tr("Refresh interval"))
                        Spacer()
                        Picker(tr("Refresh interval"), selection: $prefs.refresh) {
                            ForEach(RefreshSpeed.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented).labelsHidden().frame(width: 280)
                    }
                    Text(tr("Normal samples once per second. High samples twice a second, Low every four seconds, and Paused stops sampling (App history stops recording too)."))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }

            Section(tr("Network")) {
                Toggle(tr("Monitor per-process network usage"), isOn: $prefs.perProcessNetwork)
                Text(tr("Updates every 2–4 seconds while visible and every 8 seconds in the background. Turning this off also pauses network totals in App history. The Performance graph stays available."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Toggle(tr("Show full user names"), isOn: $prefs.fullUserNames)
                Toggle(tr("Show history for all processes"), isOn: Binding(
                    get: { prefs.historyAllProcesses },
                    set: { prefs.historyAllProcesses = $0; history.scope = $0 ? .all : .apps }))
                Toggle(tr("Confirm before ending a task"), isOn: $prefs.confirmEnd)
                LabeledContent(tr("Optional columns")) {
                    Button(tr("Choose…")) { showColumns = true }
                }
            } header: {
                Text(tr("Other options"))
            }

            Section {
                if let version { UpdateCheckRow(version: version) }
            } footer: {
                VStack(spacing: 3) {
                    if let version {
                        Text(tr("Version %@", version))
                    }
                    Text(tr("Maintained by Ctrlcvs · MIT License"))
                    Link(destination: ReleaseCheck.repositoryURL) {
                        HStack(spacing: 3) {
                            Text(tr("GitHub project"))
                            Image(systemName: "arrow.up.right").imageScale(.small)
                                .accessibilityHidden(true)
                        }
                        .foregroundStyle(Color(light: 0x0067c0, dark: 0x60cdff))
                    }
                    .buttonStyle(.plain)
                    .help(ReleaseCheck.repositoryURL.absoluteString)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .taskCommandBar(.settings) { EmptyView() }
        .sheet(isPresented: $showColumns) { ColumnChooser(prefs: prefs) }
    }
}

/// Which optional Processes columns are shown.
private struct ColumnChooser: View {
    let prefs: AppPrefs
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(tr("Optional columns")).font(.headline)
            Text(tr("Choose the columns shown on the Processes page. Name, Status, CPU and Memory always show."))
                .font(.caption).foregroundStyle(.secondary)
            ForEach(OptionalColumn.allCases) { column in
                Toggle(column.title, isOn: Binding(get: { prefs.isVisible(column) }, set: { prefs.setVisible(column, $0) }))
            }
            HStack { Spacer(); Button(tr("Done")) { dismiss() }.keyboardShortcut(.defaultAction) }
        }
        .padding(20).frame(width: 340)
    }
}
