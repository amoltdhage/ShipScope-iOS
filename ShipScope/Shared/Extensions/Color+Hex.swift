import SwiftUI
import UIKit

extension Color {
    /// Creates an adaptive color from explicit dark and light hex values.
    /// Accepts 6-digit (`#RRGGBB`) or 8-digit (`#RRGGBBAA`) hex strings.
    init(lightHex: String, darkHex: String) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? darkHex : lightHex
            return UIColor(hexString: hex)
        })
    }

    init(hex: String) {
        self.init(uiColor: UIColor(hexString: hex))
    }

    var hexString: String? {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a) else {
            return nil
        }
        return String(
            format: "#%02X%02X%02X",
            Int((min(max(r, 0), 1) * 255).rounded()),
            Int((min(max(g, 0), 1) * 255).rounded()),
            Int((min(max(b, 0), 1) * 255).rounded())
        )
    }
}

private extension UIColor {
    convenience init(hexString: String) {
        let cleaned = hexString
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)

        let r, g, b, a: CGFloat
        switch cleaned.count {
        case 8:
            r = CGFloat((value >> 24) & 0xFF) / 255.0
            g = CGFloat((value >> 16) & 0xFF) / 255.0
            b = CGFloat((value >> 8) & 0xFF) / 255.0
            a = CGFloat(value & 0xFF) / 255.0
        case 6:
            r = CGFloat((value >> 16) & 0xFF) / 255.0
            g = CGFloat((value >> 8) & 0xFF) / 255.0
            b = CGFloat(value & 0xFF) / 255.0
            a = 1.0
        default:
            r = 0; g = 0; b = 0; a = 1
        }

        self.init(red: r, green: g, blue: b, alpha: a)
    }
}
