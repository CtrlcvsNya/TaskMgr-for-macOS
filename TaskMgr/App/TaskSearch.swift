//
//  TaskSearch.swift
//  TaskMgr
//
//  A centered search field that stays expanded even when its query is empty.
//

import SwiftUI
import AppKit

extension View {
    func taskSearch(text: Binding<String>, prompt: String) -> some View {
        toolbar {
            if #available(macOS 26.0, *) {
                ToolbarItem(placement: .principal) {
                    TaskSearchField(text: text, prompt: prompt)
                }
                .sharedBackgroundVisibility(.hidden)
            } else {
                ToolbarItem(placement: .principal) {
                    TaskSearchField(text: text, prompt: prompt)
                }
            }
        }
    }
}

struct EmptySearchResults: View {
    let query: String

    var body: some View {
        ContentUnavailableView(tr("No results for “%@”", query), systemImage: "magnifyingglass",
                               description: Text(tr("Try a different search.")))
            .frame(maxHeight: .infinity)
    }
}

private struct TaskSearchField: View {
    @Binding var text: String
    let prompt: String
    @State private var focused = false
    @State private var focusRequest = 0

    var body: some View {
        HStack(spacing: 9) {
            Button { focusRequest += 1 } label: {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            }
            .keyboardShortcut("f", modifiers: .command)
            .accessibilityLabel(tr("Find"))
            SearchEditor(text: $text, prompt: prompt, focused: $focused, focusRequest: focusRequest)
                .frame(maxWidth: .infinity)
            if !text.isEmpty {
                Button { text = ""; focusRequest += 1 } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .accessibilityLabel(tr("Clear search"))
            }
        }
        .font(.system(size: 13))
        .buttonStyle(.plain)
        .padding(.horizontal, 11)
        .frame(width: 350, height: 28)
        .background(Color(light: 0xffffff, dark: 0x333333), in: RoundedRectangle(cornerRadius: 5))
        .overlay {
            RoundedRectangle(cornerRadius: 5)
                .strokeBorder(focused ? Color.accentColor : Color.primary.opacity(0.1))
                .allowsHitTesting(false)
        }
    }
}

/// Select the toolbar's field editor directly so Command-F works even when the table has focus.
private struct SearchEditor: NSViewRepresentable {
    @Binding var text: String
    let prompt: String
    @Binding var focused: Bool
    let focusRequest: Int

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.usesSingleLineMode = true
        field.font = .systemFont(ofSize: 13)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        if field.placeholderAttributedString?.string != prompt {
            field.setAccessibilityLabel(prompt)
            field.placeholderAttributedString = NSAttributedString(
                string: prompt, attributes: [.foregroundColor: NSColor(PerformanceStyle.caption)])
        }
        let request = context.coordinator.parent.focusRequest != focusRequest
        context.coordinator.parent = self
        if field.stringValue != text { field.stringValue = text }
        if request {
            DispatchQueue.main.async { field.selectText(nil) }
        }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: SearchEditor

        init(_ parent: SearchEditor) { self.parent = parent }

        func controlTextDidBeginEditing(_ obj: Notification) { parent.focused = true }
        func controlTextDidEndEditing(_ obj: Notification) { parent.focused = false }

        func controlTextDidChange(_ obj: Notification) {
            if let field = obj.object as? NSTextField { parent.text = field.stringValue }
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            guard selector == #selector(NSResponder.cancelOperation(_:)) else { return false }
            if parent.text.isEmpty {
                control.window?.makeFirstResponder(nil)
            } else {
                parent.text = ""
            }
            return true
        }
    }
}
