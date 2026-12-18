import Foundation

public struct RGBColor: Equatable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = min(max(red, 0), 255)
        self.green = min(max(green, 0), 255)
        self.blue = min(max(blue, 0), 255)
    }

    public init?(hex: String) {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("#") {
            cleaned.removeFirst()
        }

        if cleaned.count == 3 {
            cleaned = cleaned.map { "\($0)\($0)" }.joined()
        }

        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else {
            return nil
        }

        self.red = Double((value >> 16) & 0xFF)
        self.green = Double((value >> 8) & 0xFF)
        self.blue = Double(value & 0xFF)
    }

    public var hexString: String {
        String(
            format: "#%02X%02X%02X",
            Int(red.rounded()),
            Int(green.rounded()),
            Int(blue.rounded())
        )
    }
}

public enum ContrastVerdict: String, Equatable, Sendable {
    case aaaNormal = "AAA Normal"
    case aaaLarge = "AAA Large"
    case aaNormal = "AA Normal"
    case aaLarge = "AA Large"
    case fail = "Fail"

    public var passesAA: Bool {
        self != .fail
    }
}

/// Implements the WCAG 2.1/2.2 relative luminance and contrast ratio specification.
public enum ContrastCalculator {
    public static func relativeLuminance(of color: RGBColor) -> Double {
        let r = linearize(channel: color.red / 255.0)
        let g = linearize(channel: color.green / 255.0)
        let b = linearize(channel: color.blue / 255.0)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }

    public static func contrastRatio(foreground: RGBColor, background: RGBColor) -> Double {
        let l1 = relativeLuminance(of: foreground)
        let l2 = relativeLuminance(of: background)
        let lighter = max(l1, l2)
        let darker = min(l1, l2)
        return (lighter + 0.05) / (darker + 0.05)
    }

    public static func contrastRatio(foregroundHex: String, backgroundHex: String) -> Double? {
        guard let fg = RGBColor(hex: foregroundHex),
              let bg = RGBColor(hex: backgroundHex) else {
            return nil
        }
        return contrastRatio(foreground: fg, background: bg)
    }

    public static func verdict(ratio: Double, isLargeText: Bool) -> ContrastVerdict {
        if isLargeText {
            if ratio >= 4.5 {
                return .aaaLarge
            } else if ratio >= 3.0 {
                return .aaLarge
            } else {
                return .fail
            }
        } else {
            if ratio >= 7.0 {
                return .aaaNormal
            } else if ratio >= 4.5 {
                return .aaNormal
            } else {
                return .fail
            }
        }
    }

    private static func linearize(channel s: Double) -> Double {
        s <= 0.04045 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
    }
}
