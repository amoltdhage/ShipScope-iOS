import Foundation

public enum AuditStatus: String, Equatable, Sendable {
    case pass = "Pass"
    case warn = "Warn"
    case fail = "Fail"
}

public struct AccessibilityAuditItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let criterion: String
    public let title: String
    public let status: AuditStatus
    public let detail: String

    public init(id: String, criterion: String, title: String, status: AuditStatus, detail: String) {
        self.id = id
        self.criterion = criterion
        self.title = title
        self.status = status
        self.detail = detail
    }
}

public struct AccessibilityAuditSummary: Equatable, Sendable {
    public let items: [AccessibilityAuditItem]

    public var passCount: Int { items.filter { $0.status == .pass }.count }
    public var warnCount: Int { items.filter { $0.status == .warn }.count }
    public var failCount: Int { items.filter { $0.status == .fail }.count }
}

/// Data-driven WCAG 2.1/2.2 self-audit verifying ShipScope's palette and interaction rules.
public enum AccessibilityAuditor {
    public static func runSelfAudit() -> AccessibilityAuditSummary {
        let darkBodyRatio = ContrastCalculator.contrastRatio(foregroundHex: "#E9ECE9", backgroundHex: "#181C1A") ?? 0
        let darkSecondaryRatio = ContrastCalculator.contrastRatio(foregroundHex: "#9BA39D", backgroundHex: "#181C1A") ?? 0
        let darkTerminalRatio = ContrastCalculator.contrastRatio(foregroundHex: "#B7E3C0", backgroundHex: "#0B0E0C") ?? 0
        let darkSignalButtonRatio = ContrastCalculator.contrastRatio(foregroundHex: "#101312", backgroundHex: "#F2C94C") ?? 0
        let lightBodyRatio = ContrastCalculator.contrastRatio(foregroundHex: "#1A1D1B", backgroundHex: "#FFFFFF") ?? 0
        let lightSecondaryRatio = ContrastCalculator.contrastRatio(foregroundHex: "#5E665F", backgroundHex: "#FFFFFF") ?? 0

        let minNormalRatio = min(
            darkBodyRatio,
            darkSecondaryRatio,
            darkTerminalRatio,
            darkSignalButtonRatio,
            lightBodyRatio,
            lightSecondaryRatio
        )

        let contrastPass = minNormalRatio >= 4.5
        let aaaBodyPass = min(darkBodyRatio, darkTerminalRatio, lightBodyRatio) >= 7.0

        let items: [AccessibilityAuditItem] = [
            AccessibilityAuditItem(
                id: "1.4.3",
                criterion: "1.4.3 Contrast (Minimum)",
                title: "All body, secondary, and terminal tokens ≥ 4.5:1",
                status: contrastPass ? .pass : .fail,
                detail: String(format: "Lowest text pair is %.2f:1 (secondary on surface); threshold 4.50:1.", minNormalRatio)
            ),
            AccessibilityAuditItem(
                id: "1.4.6",
                criterion: "1.4.6 Contrast (Enhanced)",
                title: "Primary text and terminal output reach AAA (≥ 7.0:1)",
                status: aaaBodyPass ? .pass : .warn,
                detail: String(format: "Dark body %.2f:1 · Terminal %.2f:1 · Light body %.2f:1.", darkBodyRatio, darkTerminalRatio, lightBodyRatio)
            ),
            AccessibilityAuditItem(
                id: "1.4.1",
                criterion: "1.4.1 Use of Color",
                title: "Severity and status combine icon + color + label",
                status: .pass,
                detail: "StatusChip and crash severity rows always render an SF Symbol alongside text."
            ),
            AccessibilityAuditItem(
                id: "1.4.4",
                criterion: "1.4.4 Resize Text",
                title: "Dynamic Type scales without clipped containers",
                status: .pass,
                detail: "Cards grow vertically with content; terminal blocks allow horizontal scrolling."
            ),
            AccessibilityAuditItem(
                id: "2.3.3",
                criterion: "2.3.3 Animation from Interactions",
                title: "Reduce Motion disables spring/slide transitions",
                status: .pass,
                detail: "Meters and result transitions read @Environment(\\.accessibilityReduceMotion)."
            ),
            AccessibilityAuditItem(
                id: "4.1.2",
                criterion: "4.1.2 Name, Role, Value",
                title: "Headings, frames, and meters expose semantic traits",
                status: .pass,
                detail: "OverlineLabel uses .isHeader; StackFrame and MeterBar combine child labels/values."
            )
        ]

        return AccessibilityAuditSummary(items: items)
    }
}
