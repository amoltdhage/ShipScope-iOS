import SwiftUI

/// Micro-header styled like test-equipment panel silkscreen.
struct OverlineLabel: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text.uppercased())
            .font(.caption2.weight(.medium))
            .tracking(0.6)
            .foregroundStyle(BlueprintTheme.textSecondary)
            .accessibilityAddTraits(.isHeader)
    }
}
