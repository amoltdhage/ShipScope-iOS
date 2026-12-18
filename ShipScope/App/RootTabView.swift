import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            CrashAnalyzerView()
                .tabItem {
                    Label("Crash Analyzer", systemImage: "waveform.path.ecg")
                }

            NetworkInspectorView()
                .tabItem {
                    Label("Network", systemImage: "antenna.radiowaves.left.and.right")
                }

            PerformanceView()
                .tabItem {
                    Label("Performance", systemImage: "gauge.with.needle")
                }

            AccessibilityView()
                .tabItem {
                    Label("Accessibility", systemImage: "ear")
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
