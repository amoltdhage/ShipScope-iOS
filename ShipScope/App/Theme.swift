import SwiftUI

/// Blueprint design system tokens.
/// Dark is primary; light adapts onto warm drafting paper without losing contrast.
enum BlueprintTheme {
    // MARK: - Colors

    static let inkBackground = Color(lightHex: "#F4F3EF", darkHex: "#101312")
    static let inkSurface = Color(lightHex: "#FFFFFF", darkHex: "#181C1A")
    static let inkSurfaceRaised = Color(lightHex: "#00000008", darkHex: "#20252280")
    static let inkHairline = Color(lightHex: "#D8D6CE", darkHex: "#2B3230")

    /// Primary instrument highlighter. Keep to at most one element per view.
    static let accentSignal = Color(lightHex: "#B07E00", darkHex: "#F2C94C")
    static let accentSignalText = Color(lightHex: "#1A1D1B", darkHex: "#101312")
    static let accentLink = Color(lightHex: "#2E6B58", darkHex: "#7FB5A3")

    static let statusFatal = Color(lightHex: "#C62828", darkHex: "#E5484D")
    static let statusWarn = Color(lightHex: "#B07E00", darkHex: "#F2C94C")
    static let statusOK = Color(lightHex: "#2E7D32", darkHex: "#63C77A")
    static let statusInfo = Color(lightHex: "#2E6B58", darkHex: "#7FB5A3")

    static let textPrimary = Color(lightHex: "#1A1D1B", darkHex: "#E9ECE9")
    static let textSecondary = Color(lightHex: "#5E665F", darkHex: "#9BA39D")

    static let terminalBackground = Color(lightHex: "#EFEDE6", darkHex: "#0B0E0C")
    static let terminalText = Color(lightHex: "#255C44", darkHex: "#B7E3C0")

    // MARK: - Radii & Spacing

    static let cardCornerRadius: CGFloat = 10
    static let chipCornerRadius: CGFloat = 6
    static let cardPadding: CGFloat = 16

    // MARK: - Typography

    static func sectionTitleFont() -> Font {
        .title3.weight(.semibold)
    }

    static func monoDataFont(size: CGFloat? = nil) -> Font {
        if let size {
            return .system(size: size, weight: .regular, design: .monospaced)
        }
        return .system(.caption, design: .monospaced)
    }
}

enum AppColorSchemePreference: String, CaseIterable, Identifiable {
    case system
    case dark
    case light

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: "System"
        case .dark: "Dark"
        case .light: "Light"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .dark: .dark
        case .light: .light
        }
    }
}

enum LogFontScale: String, CaseIterable, Identifiable {
    case small
    case medium
    case large

    var id: String { rawValue }

    var label: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large"
        }
    }

    var font: Font {
        switch self {
        case .small: .system(.caption2, design: .monospaced)
        case .medium: .system(.caption, design: .monospaced)
        case .large: .system(.footnote, design: .monospaced)
        }
    }
}

enum BlueprintNavigation {
    @MainActor
    static func configureAppearances(for preference: AppColorSchemePreference = .dark) {
        let isDark: Bool = switch preference {
        case .dark: true
        case .light: false
        case .system: UITraitCollection.current.userInterfaceStyle == .dark
        }

        let background = isDark
            ? UIColor(red: 0x10 / 255.0, green: 0x13 / 255.0, blue: 0x12 / 255.0, alpha: 1)
            : UIColor(red: 0xF4 / 255.0, green: 0xF3 / 255.0, blue: 0xEF / 255.0, alpha: 1)
        let hairline = isDark
            ? UIColor(red: 0x2B / 255.0, green: 0x32 / 255.0, blue: 0x30 / 255.0, alpha: 1)
            : UIColor(red: 0xD8 / 255.0, green: 0xD6 / 255.0, blue: 0xCE / 255.0, alpha: 1)
        let textPrimary = isDark
            ? UIColor(red: 0xE9 / 255.0, green: 0xEC / 255.0, blue: 0xE9 / 255.0, alpha: 1)
            : UIColor(red: 0x1A / 255.0, green: 0x1D / 255.0, blue: 0x1B / 255.0, alpha: 1)
        let textSecondary = isDark
            ? UIColor(red: 0x9B / 255.0, green: 0xA3 / 255.0, blue: 0x9D / 255.0, alpha: 1)
            : UIColor(red: 0x5E / 255.0, green: 0x66 / 255.0, blue: 0x5F / 255.0, alpha: 1)
        let accent = isDark
            ? UIColor(red: 0xF2 / 255.0, green: 0xC9 / 255.0, blue: 0x4C / 255.0, alpha: 1)
            : UIColor(red: 0xB0 / 255.0, green: 0x7E / 255.0, blue: 0x00 / 255.0, alpha: 1)

        // Standard (scrolled / sticky inline) navigation appearance: opaque surface + hairline separator
        let standardNav = UINavigationBarAppearance()
        standardNav.configureWithOpaqueBackground()
        standardNav.backgroundColor = background
        standardNav.shadowColor = hairline
        standardNav.titleTextAttributes = [.foregroundColor: textPrimary]
        standardNav.largeTitleTextAttributes = [.foregroundColor: textPrimary]

        // Scroll-edge (top at rest) navigation appearance: matches background cleanly without divider
        let scrollEdgeNav = UINavigationBarAppearance()
        scrollEdgeNav.configureWithOpaqueBackground()
        scrollEdgeNav.backgroundColor = background
        scrollEdgeNav.shadowColor = .clear
        scrollEdgeNav.titleTextAttributes = [.foregroundColor: textPrimary]
        scrollEdgeNav.largeTitleTextAttributes = [.foregroundColor: textPrimary]

        UINavigationBar.appearance().standardAppearance = standardNav
        UINavigationBar.appearance().compactAppearance = standardNav
        UINavigationBar.appearance().scrollEdgeAppearance = scrollEdgeNav

        // Tab bar appearance: clear selected vs unselected contrast across all tabs
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithDefaultBackground()
        let itemAppearances = [
            tabAppearance.stackedLayoutAppearance,
            tabAppearance.inlineLayoutAppearance,
            tabAppearance.compactInlineLayoutAppearance
        ]
        for item in itemAppearances {
            item.selected.iconColor = accent
            item.selected.titleTextAttributes = [.foregroundColor: accent]
            item.normal.iconColor = textSecondary
            item.normal.titleTextAttributes = [.foregroundColor: textSecondary]
        }

        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
        UITabBar.appearance().tintColor = accent
        UITabBar.appearance().unselectedItemTintColor = textSecondary
    }

    @MainActor
    static func applyWindowInterfaceStyle(_ preference: AppColorSchemePreference) {
        let style: UIUserInterfaceStyle = switch preference {
        case .system: .unspecified
        case .dark: .dark
        case .light: .light
        }
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = style
            }
        }
        configureAppearances(for: preference)
    }
}

extension View {
    /// Ensures the navigation title remains visible and anchored cleanly while scrolling.
    func blueprintStickyNavigation(
        title: String,
        displayMode: NavigationBarItem.TitleDisplayMode = .large
    ) -> some View {
        self
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(displayMode)
            .toolbarBackground(BlueprintTheme.inkBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
    }
}
