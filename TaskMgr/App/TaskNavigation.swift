//
//  TaskNavigation.swift
//  TaskMgr
//
//  Compact navigation rail with optional page names and a pinned Settings button.
//

import SwiftUI

struct TaskNavigation: View {
    @Binding var selection: Page
    @AppStorage("navigationExpanded") private var expanded = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 4) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.16)) { expanded.toggle() }
            } label: {
                icon("line.3.horizontal")
            }
            .buttonStyle(NavigationButtonStyle())
            .keyboardShortcut("s", modifiers: [.command, .control])
            .accessibilityLabel(expanded ? tr("Collapse navigation") : tr("Expand navigation"))
            .help(expanded ? tr("Collapse navigation") : tr("Expand navigation"))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 4)

            ForEach(Page.allCases.filter { $0 != .settings }) { row($0) }
            Spacer(minLength: 12)
            row(.settings)
        }
        .padding(.horizontal, 5)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .frame(width: expanded ? 208 : 54)
    }

    private func icon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 16))
            .frame(width: 44, height: 38)
            .contentShape(Rectangle())
    }

    private func row(_ page: Page) -> some View {
        Button { selection = page } label: {
            HStack(spacing: 2) {
                icon(page.symbol)
                if expanded {
                    Text(page.title).font(.system(size: 14)).fixedSize()
                    Spacer(minLength: 0)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(NavigationButtonStyle(selected: page == selection))
        .accessibilityLabel(page.title)
        .accessibilityAddTraits(page == selection ? .isSelected : [])
        .help(page.title)
    }
}

private struct NavigationButtonStyle: ButtonStyle {
    var selected = false
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.primary.opacity(configuration.isPressed ? 0.1 : selected ? 0.07 : hovering ? 0.04 : 0),
                        in: RoundedRectangle(cornerRadius: 5))
            .overlay(alignment: .leading) {
                if selected {
                    Capsule().fill(Color(light: 0x0067c0, dark: 0x60cdff)).frame(width: 3, height: 18)
                }
            }
            .onHover { hovering = $0 }
    }
}
