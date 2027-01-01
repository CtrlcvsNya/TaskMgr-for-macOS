//
//  TaskCommandBar.swift
//  TaskMgr
//
//  Page heading and commands, shared by the task manager pages.
//

import SwiftUI

extension View {
    func taskCommandBar<Actions: View>(_ page: Page, subtitle: String? = nil,
                                       @ViewBuilder actions: () -> Actions) -> some View {
        VStack(spacing: 0) {
            TaskCommandBar(page: page, subtitle: subtitle, actions: actions())
            Divider()
            self
        }
    }
}

private struct TaskCommandBar<Actions: View>: View {
    let page: Page
    let subtitle: String?
    let actions: Actions
    @State private var showRunSheet = false

    var body: some View {
        HStack(spacing: 8) {
            Text(page.title).font(.system(size: 15, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            if page != .settings {
                Button { showRunSheet = true } label: {
                    Label(tr("Run new task"), systemImage: "plus.rectangle")
                }
                Divider().frame(height: 18)
            }
            actions
        }
        .buttonStyle(CommandButtonStyle())
        .labelStyle(.titleAndIcon)
        .font(.system(size: 13))
        .lineLimit(1)
        .padding(.leading, 20)
        .padding(.trailing, 14)
        .frame(height: 50)
        .background(PerformanceStyle.background)
        .sheet(isPresented: $showRunSheet) {
            RunTaskSheet { text, admin in
                do { try ProcessActions.runTask(text, admin: admin) }
                catch { ProcessActions.showError(tr("Couldn’t run that task"), error.localizedDescription) }
            }
        }
    }
}

private struct CommandButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 9)
            .frame(height: 32)
            .contentShape(Rectangle())
            .opacity(enabled ? 1 : 0.4)
            .background(Color.primary.opacity(configuration.isPressed ? 0.09 : hovering && enabled ? 0.05 : 0),
                        in: RoundedRectangle(cornerRadius: 4))
            .onHover { hovering = $0 }
    }
}
