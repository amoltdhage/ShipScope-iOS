import SwiftUI

/// Monospace terminal readout block respecting the user's log font scale preference.
struct TerminalBlock: View {
    let text: String
    var maxHeight: CGFloat?

    @AppStorage("logFontScale") private var logFontScaleRaw: String = LogFontScale.medium.rawValue

    private var logFont: Font {
        (LogFontScale(rawValue: logFontScaleRaw) ?? .medium).font
    }

    var body: some View {
        ScrollView([.horizontal, .vertical]) {
            Text(text)
                .font(logFont)
                .foregroundStyle(BlueprintTheme.terminalText)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
        }
        .frame(maxHeight: maxHeight)
        .background(
            RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                .fill(BlueprintTheme.terminalBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                .stroke(BlueprintTheme.inkHairline, lineWidth: 1)
        )
    }
}
