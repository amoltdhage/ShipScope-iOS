import ShipScopeCore
import SwiftUI

struct PerformanceView: View {
    @State private var monitor = DeviceMetricsMonitor()

    private var memoryTone: StatusTone {
        switch monitor.guidance.level {
        case .healthy: .ok
        case .watch: .info
        case .elevated: .warn
        case .critical: .fatal
        }
    }

    private var cpuTone: StatusTone {
        switch monitor.cpuUsagePercent {
        case 80...: .fatal
        case 50..<80: .warn
        default: .ok
        }
    }

    private var thermalInfo: (label: String, icon: String, tone: StatusTone) {
        switch monitor.thermalState {
        case .nominal: ("Nominal", "thermometer.low", .ok)
        case .fair: ("Fair", "thermometer.medium", .info)
        case .serious: ("Serious", "thermometer.high", .warn)
        case .critical: ("Critical", "flame.fill", .fatal)
        @unknown default: ("Unknown", "thermometer.medium", .info)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    memoryCard
                    cpuCard
                    powerAndThermalCard
                    lifecycleCard
                }
                .padding(16)
            }
            .background(BlueprintTheme.inkBackground.ignoresSafeArea())
            .navigationTitle("Performance")
            .onAppear {
                monitor.startSampling()
            }
            .onDisappear {
                monitor.stopSampling()
            }
        }
    }

    private var memoryCard: some View {
        ScopeCard(overline: "Memory") {
            HStack {
                StatusChip(monitor.guidance.level.rawValue, tone: memoryTone)
                Spacer()
                Text("Jetsam scale · 2048 MB")
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(BlueprintTheme.textSecondary)
            }

            MeterBar(
                label: "Resident Footprint",
                value: monitor.residentMemoryMB,
                maxValue: 2048,
                formattedValue: String(format: "%.1f MB", monitor.residentMemoryMB),
                tone: memoryTone
            )

            MeterBar(
                label: "Available Headroom",
                value: monitor.availableMemoryMB,
                maxValue: 2048,
                formattedValue: String(format: "%.0f MB", monitor.availableMemoryMB),
                tone: monitor.availableMemoryMB < 200 ? .warn : .ok
            )

            Text(monitor.guidance.message)
                .font(.caption)
                .foregroundStyle(BlueprintTheme.textSecondary)
        }
    }

    private var cpuCard: some View {
        ScopeCard(overline: "CPU") {
            MeterBar(
                label: "Host CPU Load",
                value: monitor.cpuUsagePercent,
                maxValue: 100,
                formattedValue: String(format: "%.1f%%", monitor.cpuUsagePercent),
                tone: cpuTone
            )

            Text("Computed from HOST_CPU_LOAD_INFO tick deltas across user, system, and idle states.")
                .font(.caption)
                .foregroundStyle(BlueprintTheme.textSecondary)
        }
    }

    private var powerAndThermalCard: some View {
        ScopeCard(overline: "Power & Thermal") {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Battery Level")
                        .font(.subheadline)
                        .foregroundStyle(BlueprintTheme.textPrimary)
                    Text(monitor.batteryStateLabel)
                        .font(.caption)
                        .foregroundStyle(BlueprintTheme.textSecondary)
                }
                Spacer()
                Text(monitor.batteryLevelPercent.map { String(format: "%.0f%%", $0) } ?? "N/A")
                    .font(.system(.title3, design: .monospaced).weight(.semibold))
                    .foregroundStyle(BlueprintTheme.textPrimary)
            }

            Divider()
                .overlay(BlueprintTheme.inkHairline)

            HStack {
                Text("Thermal State")
                    .font(.subheadline)
                    .foregroundStyle(BlueprintTheme.textPrimary)
                Spacer()
                StatusChip(thermalInfo.label, icon: thermalInfo.icon, tone: thermalInfo.tone)
            }
        }
    }

    private var lifecycleCard: some View {
        ScopeCard(overline: "Lifecycle") {
            HStack {
                StatusChip(
                    monitor.isSampling ? "Sampling · 1.0s" : "Paused",
                    icon: monitor.isSampling ? "waveform" : "pause.circle",
                    tone: monitor.isSampling ? .ok : .info
                )
                Spacer()
                Text("Ticks: \(monitor.sampleCount)")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(BlueprintTheme.textSecondary)
            }

            Text("Feature demo: the polling Task starts in onAppear, enables UIDevice battery monitoring only while visible, and cancels cleanly in onDisappear to avoid idle CPU wakeups.")
                .font(.caption)
                .foregroundStyle(BlueprintTheme.textSecondary)
        }
    }
}
