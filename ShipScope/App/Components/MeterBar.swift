import SwiftUI

/// Linear instrument meter with right-aligned monospaced readout.
struct MeterBar: View {
    let label: String
    let value: Double
    let maxValue: Double
    let formattedValue: String
    let tone: StatusTone

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var fraction: Double {
        guard maxValue > 0 else { return 0 }
        return min(max(value / maxValue, 0), 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(BlueprintTheme.textPrimary)
                Spacer()
                Text(formattedValue)
                    .font(.system(.caption, design: .monospaced).weight(.medium))
                    .foregroundStyle(BlueprintTheme.textPrimary)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(BlueprintTheme.terminalBackground)
                        .overlay(
                            Capsule()
                                .stroke(BlueprintTheme.inkHairline, lineWidth: 0.75)
                        )

                    Capsule()
                        .fill(tone.color)
                        .frame(width: max(proxy.size.width * fraction, fraction > 0 ? 4 : 0))
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: fraction)
                }
            }
            .frame(height: 6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(formattedValue)
    }
}
