import SwiftUI

struct SettingsView: View {
    @AppStorage("preferredTheme") private var preferredThemeRaw: String = AppColorSchemePreference.dark.rawValue
    @AppStorage("logFontScale") private var logFontScaleRaw: String = LogFontScale.medium.rawValue

    private let skillsPitch: [(title: String, detail: String)] = [
        ("Crash & Symbol Analysis", "I built a pure-Foundation parser for classic Apple .crash reports and two-part .ips JSON payloads, mapping Mach exceptions and Swift traps to actionable fixes."),
        ("HTTP & cURL Inspection", "I isolated URLSession behind a Sendable protocol with request building, 50-entry history replay, and shell-escaped cURL export."),
        ("Device Telemetry & Lifecycle", "I read resident footprint, available Jetsam headroom, delta CPU load, and thermal state with strict onAppear/onDisappear task cancellation."),
        ("WCAG 2.1/2.2 AA Engineering", "I implemented the sRGB relative-luminance contrast equation and an automated self-audit verifying ShipScope's own Blueprint palette."),
        ("Testing & Swift 6 Concurrency", "I separated pure logic into ShipScopeCore for fast unit tests alongside XCUITest smoke coverage under strict concurrency."),
        ("Release Discipline", "I maintain weekly Wednesday TestFlight release candidates with an explicit zero-collection privacy manifest.")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    appearanceCard
                    aboutCard
                    privacyAndCreditsCard
                }
                .padding(16)
            }
            .background(BlueprintTheme.inkBackground.ignoresSafeArea())
            .navigationTitle("Settings")
        }
    }

    private var appearanceCard: some View {
        ScopeCard(overline: "Appearance & Logs") {
            VStack(alignment: .leading, spacing: 6) {
                Text("Color Theme")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(BlueprintTheme.textPrimary)

                Picker("Color Theme", selection: $preferredThemeRaw) {
                    ForEach(AppColorSchemePreference.allCases) { option in
                        Text(option.label).tag(option.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("settings.themePicker")
            }

            Divider()
                .overlay(BlueprintTheme.inkHairline)

            VStack(alignment: .leading, spacing: 6) {
                Text("Monospace Log Size")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(BlueprintTheme.textPrimary)

                Picker("Monospace Log Size", selection: $logFontScaleRaw) {
                    ForEach(LogFontScale.allCases) { scale in
                        Text(scale.label).tag(scale.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("settings.logFontPicker")
            }

            TerminalBlock(text: "0  ShopMate  0x104a3b000 CartViewController.applyDiscount() + 344")
        }
    }

    private var aboutCard: some View {
        ScopeCard(overline: "About This App") {
            Text("ShipScope is my pocket iOS diagnostics bench — built 100% offline in SwiftUI without third-party dependencies.")
                .font(.subheadline)
                .foregroundStyle(BlueprintTheme.textPrimary)

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(skillsPitch.enumerated()), id: \.offset) { idx, item in
                    HStack(alignment: .top, spacing: 10) {
                        NumberBadge(index: idx + 1)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(BlueprintTheme.textPrimary)
                            Text(item.detail)
                                .font(.caption)
                                .foregroundStyle(BlueprintTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }

    private var privacyAndCreditsCard: some View {
        ScopeCard(overline: "Privacy & Credits") {
            HStack {
                StatusChip("Data Not Collected", icon: "lock.shield.fill", tone: .ok)
                Spacer()
                Text("v1.0.0")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(BlueprintTheme.textSecondary)
            }

            Text("All crash parsing, contrast math, and performance sampling run locally on-device. Network requests go only to URLs you explicitly submit.")
                .font(.caption)
                .foregroundStyle(BlueprintTheme.textSecondary)

            Text("Sample crash logs use anonymized synthetic ShopMate traces representing common production Mach and Swift runtime failures.")
                .font(.caption2)
                .foregroundStyle(BlueprintTheme.textSecondary)
        }
    }
}
