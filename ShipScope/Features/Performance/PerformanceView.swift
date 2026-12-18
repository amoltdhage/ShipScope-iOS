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
                VStack(alignment: .leading, spacing: 14) {
                    memoryCard
                    cpuCard
                    powerAndThermalCard
                    lifecycleCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 16)
            }
            .background(BlueprintTheme.inkBackground.ignoresSafeArea())
            .blueprintStickyNavigation(title: "Performance")
            .onAppear {
                monitor.startSampling()
            }
            .onDisappear {
                monitor.stopSampling()
            }
        }
    }

    private var memoryCard: some View {
        let effectiveTone: StatusTone = monitor.isAvailableMemorySupported ? memoryTone : .info
        let statusLabel = monitor.isAvailableMemorySupported ? monitor.guidance.level.rawValue : "Simulator"
        let headroomLabel = monitor.isAvailableMemorySupported
            ? String(format: "%.0f MB", monitor.availableMemoryMB)
            : "Unbounded"
        let guidanceText = monitor.isAvailableMemorySupported
            ? monitor.guidance.message
            : "iOS Simulator does not enforce per-process Jetsam limits; available headroom is measured via os_proc_available_memory() on physical hardware."

        return ScopeCard(overline: "Memory") {
            HStack {
                StatusChip(statusLabel, tone: effectiveTone)
                Spacer()
                Text(String(format: "Peak %.1f MB", monitor.peakResidentMemoryMB))
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(BlueprintTheme.textSecondary)
            }

            MeterBar(
                label: "Resident Footprint",
                value: monitor.residentMemoryMB,
                maxValue: 2048,
                formattedValue: String(format: "%.1f MB", monitor.residentMemoryMB),
                tone: effectiveTone
            )

            MeterBar(
                label: "Available Headroom",
                value: monitor.isAvailableMemorySupported ? monitor.availableMemoryMB : 2048,
                maxValue: 2048,
                formattedValue: headroomLabel,
                tone: monitor.isAvailableMemorySupported ? (monitor.availableMemoryMB < 200 ? .warn : .ok) : .info
            )

            SparklinePlot(
                samples: monitor.memoryHistoryMB,
                maxValue: max((monitor.memoryHistoryMB.max() ?? 100) * 1.3, 128),
                strokeColor: effectiveTone.color
            )

            Text(guidanceText)
                .font(.caption)
                .foregroundStyle(BlueprintTheme.textSecondary)
        }
    }

    private var cpuCard: some View {
        ScopeCard(overline: "CPU") {
            HStack {
                OverlineLabel("30s Trace")
                Spacer()
                Text(String(format: "Peak %.1f%%", monitor.peakCPUUsagePercent))
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(BlueprintTheme.textSecondary)
            }

            MeterBar(
                label: "Host CPU Load",
                value: monitor.cpuUsagePercent,
                maxValue: 100,
                formattedValue: String(format: "%.1f%%", monitor.cpuUsagePercent),
                tone: cpuTone
            )

            SparklinePlot(
                samples: monitor.cpuHistoryPercent,
                maxValue: 100,
                strokeColor: cpuTone.color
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

                Button("Reset Peaks") {
                    monitor.resetPeaks()
                }
                .font(.caption2.weight(.medium))
                .foregroundStyle(BlueprintTheme.accentLink)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                        .fill(BlueprintTheme.inkSurfaceRaised)
                )
            }

            Text("Feature demo: the polling Task starts in onAppear, enables UIDevice battery monitoring only while visible, and cancels cleanly in onDisappear.")
                .font(.caption)
                .foregroundStyle(BlueprintTheme.textSecondary)
        }
    }
}

private struct SparklinePlot: View {
    let samples: [Double]
    let maxValue: Double
    let strokeColor: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                    .fill(BlueprintTheme.terminalBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                            .stroke(BlueprintTheme.inkHairline, lineWidth: 1)
                    )

                if samples.count >= 2, maxValue > 0 {
                    Path { path in
                        let width = proxy.size.width - 12
                        let height = proxy.size.height - 12
                        let count = samples.count

                        for (idx, sample) in samples.enumerated() {
                            let x = 6 + (CGFloat(idx) / CGFloat(max(count - 1, 1))) * width
                            let clamped = min(max(sample / maxValue, 0), 1)
                            let y = 6 + (1 - CGFloat(clamped)) * height
                            if idx == 0 {
                                path.move(to: CGPoint(x: x, y: y))
                            } else {
                                path.addLine(to: CGPoint(x: x, y: y))
                            }
                        }
                    }
                    .stroke(strokeColor, style: StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round))
                } else {
                    Text("Collecting trace…")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(BlueprintTheme.textSecondary)
                }
            }
        }
        .frame(height: 44)
        .accessibilityHidden(true)
    }
}
