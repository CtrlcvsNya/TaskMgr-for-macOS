import SwiftUI

/// Keep the hover target stable while the latest reading changes.
private struct PerformanceTip: Equatable {
    let point: CGPoint
    let title: String
    let value: String?
    let detail: String?
}

private struct PerformanceTipKey: PreferenceKey {
    static let defaultValue: PerformanceTip? = nil

    static func reduce(value: inout PerformanceTip?, nextValue: () -> PerformanceTip?) {
        if let next = nextValue() { value = next }
    }
}

private struct PerformanceHover: ViewModifier {
    let title: String
    let value: String?
    let detail: String?
    @State private var point: CGPoint?
    @State private var visible = false

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .onContinuousHover(coordinateSpace: .named("performancePage")) { phase in
                switch phase {
                case .active(let position):
                    point = position
                case .ended:
                    point = nil
                    visible = false
                }
            }
            .task(id: point != nil) {
                guard point != nil else { return }
                try? await Task.sleep(for: .milliseconds(220))
                if !Task.isCancelled { visible = true }
            }
            .preference(key: PerformanceTipKey.self, value: visible ? point.map {
                PerformanceTip(point: $0, title: title, value: value, detail: detail)
            } : nil)
            .accessibilityHint(detail ?? "")
    }
}

extension View {
    func performanceTip(_ title: String, value: String? = nil, detail: String? = nil) -> some View {
        modifier(PerformanceHover(title: title, value: value, detail: detail))
    }

    /// Draw above both scroll views so a small graph never clips its own tooltip.
    func performanceTipLayer() -> some View {
        coordinateSpace(name: "performancePage")
            .overlayPreferenceValue(PerformanceTipKey.self) { tip in
                if let tip {
                    GeometryReader { page in
                        PerformanceTipBubble(tip: tip, bounds: page.size)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
    }
}

private struct PerformanceTipBubble: View {
    let tip: PerformanceTip
    let bounds: CGSize

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(tip.title).fontWeight(.semibold).lineLimit(2)
                if let value = tip.value {
                    Text(value).monospacedDigit().fixedSize()
                }
            }
            if let detail = tip.detail {
                Text(detail).foregroundStyle(Color(light: 0x434343, dark: 0xd5d5d5))
            }
        }
        .font(.system(size: 12))
        .foregroundStyle(.primary)
        .frame(width: tip.detail == nil ? nil : 264, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color(light: 0xffffff, dark: 0x292929), in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.primary.opacity(0.23)))
        .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
        .visualEffect { content, geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let x = min(tip.point.x + 12, bounds.width - width - 6)
            let y = tip.point.y + height + 24 <= bounds.height ? tip.point.y + 18 : tip.point.y - height - 10
            return content.offset(x: max(6, x), y: max(6, y))
        }
    }
}
