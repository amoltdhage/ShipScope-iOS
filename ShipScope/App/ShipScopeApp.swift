import SwiftUI

@main
struct ShipScopeApp: App {
    @AppStorage("preferredTheme") private var preferredThemeRaw: String = AppColorSchemePreference.dark.rawValue

    init() {
        BlueprintNavigation.configureNavigationBarAppearance()
    }

    private var themePreference: AppColorSchemePreference {
        AppColorSchemePreference(rawValue: preferredThemeRaw) ?? .dark
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .preferredColorScheme(themePreference.colorScheme)
                .tint(BlueprintTheme.accentSignal)
                .onAppear {
                    BlueprintNavigation.applyWindowInterfaceStyle(themePreference)
                }
                .onChange(of: preferredThemeRaw) { _, _ in
                    BlueprintNavigation.applyWindowInterfaceStyle(themePreference)
                }
        }
    }
}
