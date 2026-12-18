import SwiftUI

enum AppTab: String, CaseIterable, Hashable, Identifiable {
    case crashes
    case network
    case metrics
    case audit
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .crashes: "Crashes"
        case .network: "Network"
        case .metrics: "Metrics"
        case .audit: "Audit"
        case .settings: "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .crashes: "waveform.path.ecg"
        case .network: "antenna.radiowaves.left.and.right"
        case .metrics: "gauge.with.needle"
        case .audit: "ear"
        case .settings: "gearshape"
        }
    }
}

struct RootTabView: View {
    @State private var selectedTab: AppTab = .crashes
    @State private var isKeyboardVisible = false

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $selectedTab) {
                CrashAnalyzerView()
                    .tag(AppTab.crashes)
                    .toolbar(.hidden, for: .tabBar)

                NetworkInspectorView()
                    .tag(AppTab.network)
                    .toolbar(.hidden, for: .tabBar)

                PerformanceView()
                    .tag(AppTab.metrics)
                    .toolbar(.hidden, for: .tabBar)

                AccessibilityView()
                    .tag(AppTab.audit)
                    .toolbar(.hidden, for: .tabBar)

                SettingsView()
                    .tag(AppTab.settings)
                    .toolbar(.hidden, for: .tabBar)
            }

            if !isKeyboardVisible {
                BlueprintTabBar(selectedTab: $selectedTab)
            }
        }
        .background(BlueprintTheme.inkBackground.ignoresSafeArea())
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            isKeyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            isKeyboardVisible = false
        }
    }
}

/// Docked, non-overlapping Blueprint tab bar anchored cleanly below scroll content.
private struct BlueprintTabBar: View {
    @Binding var selectedTab: AppTab

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(BlueprintTheme.inkHairline)
                .frame(height: 1)

            HStack(spacing: 0) {
                ForEach(AppTab.allCases) { tab in
                    let isSelected = selectedTab == tab
                    Button {
                        if selectedTab != tab {
                            selectedTab = tab
                            Haptics.lightImpact()
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Capsule()
                                .fill(isSelected ? BlueprintTheme.accentSignal : Color.clear)
                                .frame(width: 24, height: 2.5)

                            Image(systemName: tab.systemImage)
                                .font(.system(size: 18, weight: isSelected ? .semibold : .regular))
                                .frame(height: 22)

                            Text(tab.title)
                                .font(.caption2.weight(isSelected ? .semibold : .regular))
                                .lineLimit(1)
                        }
                        .foregroundStyle(isSelected ? BlueprintTheme.accentSignal : BlueprintTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 6)
                        .padding(.bottom, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(tab.title)
                    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
                    .accessibilityIdentifier("tab.\(tab.rawValue)")
                }
            }
            .padding(.horizontal, 6)
        }
        .background(BlueprintTheme.inkSurface.ignoresSafeArea(edges: .bottom))
    }
}

#Preview {
    RootTabView()
}
