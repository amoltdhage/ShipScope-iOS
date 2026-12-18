import SwiftUI

enum AppTab: String, CaseIterable, Hashable, Identifiable {
    case crashes
    case network
    case metrics
    case audit
    case settings

    var id: String { rawValue }
}

struct RootTabView: View {
    @State private var selectedTab: AppTab = .crashes

    var body: some View {
        TabView(selection: $selectedTab) {
            CrashAnalyzerView()
                .tag(AppTab.crashes)
                .tabItem {
                    Label("Crashes", systemImage: "waveform.path.ecg")
                }

            NetworkInspectorView()
                .tag(AppTab.network)
                .tabItem {
                    Label("Network", systemImage: "antenna.radiowaves.left.and.right")
                }

            PerformanceView()
                .tag(AppTab.metrics)
                .tabItem {
                    Label("Metrics", systemImage: "gauge.with.needle")
                }

            AccessibilityView()
                .tag(AppTab.audit)
                .tabItem {
                    Label("Audit", systemImage: "ear")
                }

            SettingsView()
                .tag(AppTab.settings)
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
        .tint(BlueprintTheme.accentSignal)
        .background(BlueprintTheme.inkBackground)
    }
}

#Preview {
    RootTabView()
}
