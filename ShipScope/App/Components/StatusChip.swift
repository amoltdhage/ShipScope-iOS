import SwiftUI

enum StatusTone {
    case ok
    case warn
    case fatal
    case info

    var color: Color {
        switch self {
        case .ok: BlueprintTheme.statusOK
        case .warn: BlueprintTheme.statusWarn
        case .fatal: BlueprintTheme.statusFatal
        case .info: BlueprintTheme.statusInfo
        }
    }

    var defaultIcon: String {
        switch self {
        case .ok: "checkmark.circle.fill"
        case .warn: "exclamationmark.triangle.fill"
        case .fatal: "xmark.octagon.fill"
        case .info: "info.circle.fill"
        }
    }
}

/// Icon + label chip so severity or state is never conveyed by color alone.
struct StatusChip: View {
    let text: String
    let icon: String
    let tone: StatusTone

    init(_ text: String, icon: String? = nil, tone: StatusTone) {
        self.text = text
        self.icon = icon ?? tone.defaultIcon
        self.tone = tone
    }

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.caption2.weight(.semibold))
            Text(text)
                .font(.system(.caption, design: .monospaced).weight(.medium))
        }
        .foregroundStyle(tone.color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                .fill(tone.color.opacity(0.14))
        )
        .overlay(
            RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                .stroke(tone.color.opacity(0.32), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}
