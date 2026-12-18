import Foundation

public enum MemoryPressureLevel: String, Equatable, Sendable {
    case healthy = "Healthy"
    case watch = "Watch"
    case elevated = "Elevated"
    case critical = "Critical"
}

public struct MemoryGuidance: Equatable, Sendable {
    public let level: MemoryPressureLevel
    public let message: String

    public init(level: MemoryPressureLevel, message: String) {
        self.level = level
        self.message = message
    }
}

/// Evaluates app memory footprint against available Jetsam headroom.
public enum MemoryPressureAdvisor {
    public static func evaluate(residentMB: Double, availableMB: Double) -> MemoryGuidance {
        let clampedAvailable = max(0, availableMB)
        let clampedResident = max(0, residentMB)

        if clampedAvailable < 50 {
            return MemoryGuidance(
                level: .critical,
                message: "Available memory is below 50 MB — iOS may Jetsam-kill your app. Purge caches and release image buffers immediately."
            )
        }

        if clampedAvailable < 200 {
            return MemoryGuidance(
                level: .elevated,
                message: "Available memory is below 200 MB — respond to didReceiveMemoryWarning and trim in-memory caches."
            )
        }

        let totalBudget = clampedResident + clampedAvailable
        if totalBudget > 0 && (clampedResident / totalBudget) > 0.70 {
            return MemoryGuidance(
                level: .watch,
                message: "Resident footprint exceeds 70% of current memory headroom — watch for decoded bitmaps and retain cycles."
            )
        }

        return MemoryGuidance(
            level: .healthy,
            message: "Memory footprint is healthy with comfortable headroom before Jetsam pressure."
        )
    }
}
