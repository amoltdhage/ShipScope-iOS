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
    static func configureNavigationBarAppearance() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithDefaultBackground()
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = nil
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
    }
}
