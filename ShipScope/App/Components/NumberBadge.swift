import SwiftUI

/// Circled monospaced step index for remediation checklists.
struct NumberBadge: View {
    let index: Int

    var body: some View {
        Text("\(index)")
            .font(.system(.caption2, design: .monospaced).weight(.semibold))
            .foregroundStyle(BlueprintTheme.accentLink)
            .frame(width: 22, height: 22)
            .background(
                Circle()
                    .fill(BlueprintTheme.inkSurfaceRaised)
            )
            .overlay(
                Circle()
                    .stroke(BlueprintTheme.inkHairline, lineWidth: 1)
            )
            .accessibilityHidden(true)
    }
}
