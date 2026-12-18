import ShipScopeCore
import SwiftUI

struct AccessibilityView: View {
    @State private var foregroundHex: String = "#E9ECE9"
    @State private var backgroundHex: String = "#181C1A"
    @State private var isLargeText: Bool = false
    @State private var dynamicTypePointSize: Double = 17

    private let auditSummary = AccessibilityAuditor.runSelfAudit()

    private let voiceOverTips: [String] = [
        "Turn on VoiceOver via Control Center or side-button triple-click; swipe right sequentially instead of tapping elements.",
        "Set the Rotor (two-finger twist) to Headings to verify every section OverlineLabel exposes .isHeader.",
        "Run Xcode Accessibility Inspector → Audit tab on every build to catch missing labels and tap targets below 44×44 pt.",
        "Combine multi-part rows like stack frames and meters with .accessibilityElement(children: .combine).",
        "Test at AX3+ Dynamic Type and Reduce Motion enabled — never clip text inside fixed-height frames."
    ]

    private var contrastResult: (ratio: Double, verdict: ContrastVerdict, fg: RGBColor, bg: RGBColor)? {
        guard let fg = RGBColor(hex: foregroundHex),
              let bg = RGBColor(hex: backgroundHex) else {
            return nil
        }
        let ratio = ContrastCalculator.contrastRatio(foreground: fg, background: bg)
        let verdict = ContrastCalculator.verdict(ratio: ratio, isLargeText: isLargeText)
        return (ratio, verdict, fg, bg)
    }

    private var foregroundPickerBinding: Binding<Color> {
        Binding(
            get: { Color(hex: RGBColor(hex: foregroundHex)?.hexString ?? "#E9ECE9") },
            set: { newColor in
                if let hex = newColor.hexString {
                    foregroundHex = hex
                }
            }
        )
    }

    private var backgroundPickerBinding: Binding<Color> {
        Binding(
            get: { Color(hex: RGBColor(hex: backgroundHex)?.hexString ?? "#181C1A") },
            set: { newColor in
                if let hex = newColor.hexString {
                    backgroundHex = hex
                }
            }
        )
    }

    private var dynamicTypeStepName: String {
        switch dynamicTypePointSize {
        case ..<13: "xSmall"
        case 13..<15: "Small"
        case 15..<17: "Medium"
        case 17..<19: "Large (Default)"
        case 19..<21: "xLarge"
        case 21..<24: "xxLarge"
        case 24..<28: "xxxLarge"
        case 28..<34: "AX1"
        case 34..<40: "AX2"
        case 40..<47: "AX3"
        case 47..<54: "AX4"
        default: "AX5"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    selfAuditCard
                    contrastCalculatorCard
                    dynamicTypeCard
                    voiceOverGuideCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .contentMargins(.bottom, 12, for: .scrollContent)
            .blueprintKeyboardDismissal()
            .background(BlueprintTheme.inkBackground.ignoresSafeArea())
            .blueprintStickyNavigation(title: "Accessibility")
        }
    }

    private var selfAuditCard: some View {
        ScopeCard(overline: "WCAG Self-Audit") {
            HStack(spacing: 8) {
                StatusChip("\(auditSummary.passCount) Pass", tone: .ok)
                if auditSummary.warnCount > 0 {
                    StatusChip("\(auditSummary.warnCount) Warn", tone: .warn)
                }
                StatusChip("\(auditSummary.failCount) Fail", tone: auditSummary.failCount == 0 ? .ok : .fatal)
            }

            VStack(spacing: 10) {
                ForEach(auditSummary.items) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .top) {
                            Text(item.criterion)
                                .font(.system(.caption, design: .monospaced).weight(.semibold))
                                .foregroundStyle(BlueprintTheme.accentLink)
                            Spacer()
                            StatusChip(item.status.rawValue, tone: tone(for: item.status))
                        }

                        Text(item.title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(BlueprintTheme.textPrimary)

                        Text(item.detail)
                            .font(.caption)
                            .foregroundStyle(BlueprintTheme.textSecondary)
                    }
                    .padding(.vertical, 4)

                    if item.id != auditSummary.items.last?.id {
                        Divider()
                            .overlay(BlueprintTheme.inkHairline)
                    }
                }
            }
        }
    }

    private var contrastCalculatorCard: some View {
        ScopeCard(overline: "Contrast Calculator") {
            HStack(alignment: .bottom, spacing: 8) {
                hexField(
                    title: "Foreground",
                    text: $foregroundHex,
                    pickerColor: foregroundPickerBinding,
                    identifier: "a11y.fgHex"
                )

                Button {
                    let oldFG = foregroundHex
                    foregroundHex = backgroundHex
                    backgroundHex = oldFG
                    Haptics.lightImpact()
                } label: {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(BlueprintTheme.accentLink)
                        .frame(width: 34, height: 34)
                        .background(
                            RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                                .fill(BlueprintTheme.inkSurfaceRaised)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                                .stroke(BlueprintTheme.inkHairline, lineWidth: 1)
                        )
                }
                .accessibilityLabel("Swap foreground and background colors")

                hexField(
                    title: "Background",
                    text: $backgroundHex,
                    pickerColor: backgroundPickerBinding,
                    identifier: "a11y.bgHex"
                )
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    presetButton(title: "Blueprint Dark", fg: "#E9ECE9", bg: "#181C1A")
                    presetButton(title: "Amber CTA", fg: "#101312", bg: "#F2C94C")
                    presetButton(title: "AA Boundary", fg: "#767676", bg: "#FFFFFF")
                    presetButton(title: "Low Contrast", fg: "#CCCCCC", bg: "#FFFFFF")
                }
            }

            Toggle("Large text (≥ 18 pt or ≥ 14 pt bold)", isOn: $isLargeText)
                .font(.subheadline)
                .foregroundStyle(BlueprintTheme.textPrimary)
                .tint(BlueprintTheme.accentLink)

            if let result = contrastResult {
                HStack(spacing: 14) {
                    Text("Aa")
                        .font(.system(size: isLargeText ? 24 : 18, weight: isLargeText ? .bold : .regular))
                        .foregroundStyle(Color(hex: result.fg.hexString))
                        .frame(width: 68, height: 52)
                        .background(
                            RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                                .fill(Color(hex: result.bg.hexString))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                                .stroke(BlueprintTheme.inkHairline, lineWidth: 1)
                        )
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(String(format: "%.2f : 1", result.ratio))
                            .font(.system(.title3, design: .monospaced).weight(.semibold))
                            .foregroundStyle(BlueprintTheme.textPrimary)
                            .accessibilityIdentifier("a11y.contrastRatio")

                        StatusChip(
                            result.verdict.rawValue,
                            tone: result.verdict.passesAA ? .ok : .fatal
                        )
                    }

                    Spacer()
                }
            } else {
                StatusChip("Enter valid 3 or 6-digit hex colors", tone: .warn)
            }
        }
    }

    private var dynamicTypeCard: some View {
        ScopeCard(overline: "Dynamic Type Preview") {
            HStack {
                Text("\(Int(dynamicTypePointSize)) pt")
                    .font(.system(.caption, design: .monospaced).weight(.semibold))
                    .foregroundStyle(BlueprintTheme.textPrimary)
                Spacer()
                StatusChip(dynamicTypeStepName, icon: "textformat.size", tone: .info)
            }

            Slider(value: $dynamicTypePointSize, in: 12...60, step: 1)
                .tint(BlueprintTheme.accentLink)
                .accessibilityLabel("Dynamic Type preview size")
                .accessibilityValue("\(Int(dynamicTypePointSize)) points, \(dynamicTypeStepName)")

            Text("Thread 0 Crashed: CartViewController.applyDiscount()")
                .font(.system(size: dynamicTypePointSize, weight: .medium))
                .foregroundStyle(BlueprintTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                        .fill(BlueprintTheme.inkSurfaceRaised)
                )
        }
    }

    private var voiceOverGuideCard: some View {
        ScopeCard(overline: "VoiceOver Testing Guide") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(voiceOverTips.enumerated()), id: \.offset) { idx, tip in
                    HStack(alignment: .top, spacing: 10) {
                        NumberBadge(index: idx + 1)
                        Text(tip)
                            .font(.subheadline)
                            .foregroundStyle(BlueprintTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func hexField(
        title: String,
        text: Binding<String>,
        pickerColor: Binding<Color>,
        identifier: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(BlueprintTheme.textSecondary)
            HStack(spacing: 6) {
                ColorPicker("", selection: pickerColor, supportsOpacity: false)
                    .labelsHidden()
                    .frame(width: 24, height: 24)

                TextField("#RRGGBB", text: text)
                    .font(.system(.caption, design: .monospaced))
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier(identifier)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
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

    private func presetButton(title: String, fg: String, bg: String) -> some View {
        Button {
            foregroundHex = fg
            backgroundHex = bg
        } label: {
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(BlueprintTheme.textPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                        .fill(BlueprintTheme.inkSurfaceRaised)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                        .stroke(BlueprintTheme.inkHairline, lineWidth: 1)
                )
        }
    }

    private func tone(for status: AuditStatus) -> StatusTone {
        switch status {
        case .pass: .ok
        case .warn: .warn
        case .fail: .fatal
        }
    }
}
