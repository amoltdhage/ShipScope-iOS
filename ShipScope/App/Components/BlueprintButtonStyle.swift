import SwiftUI

/// Primary Blueprint action button: clean neutral surface when disabled, crisp amber when active.
struct BlueprintPrimaryButtonStyle: ButtonStyle {
    let isEnabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .foregroundStyle(isEnabled ? BlueprintTheme.accentSignalText : BlueprintTheme.textSecondary)
            .background(
                RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                    .fill(isEnabled ? BlueprintTheme.accentSignal : BlueprintTheme.inkSurfaceRaised)
            )
            .overlay(
                RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                    .stroke(isEnabled ? Color.clear : BlueprintTheme.inkHairline, lineWidth: 1)
            )
            .opacity(configuration.isPressed && isEnabled ? 0.85 : 1.0)
    }
}
