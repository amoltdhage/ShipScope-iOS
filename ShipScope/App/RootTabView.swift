import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            CrashAnalyzerView()
                .tabItem {
                    Label("Crashes", systemImage: "waveform.path.ecg")
                }

            NetworkInspectorView()
                .tabItem {
                    Label("Network", systemImage: "antenna.radiowaves.left.and.right")
                }

            PerformanceView()
                .tabItem {
                    Label("Metrics", systemImage: "gauge.with.needle")
                }

            AccessibilityView()
                .tabItem {
                    Label("Audit", systemImage: "ear")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
        .background(BlueprintTheme.inkBackground)
    }
}

#Preview {
    RootTabView()
}
