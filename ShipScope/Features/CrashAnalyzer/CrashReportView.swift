import ShipScopeCore
import SwiftUI

struct CrashReportView: View {
    let report: CrashReport

    private var severityTone: StatusTone {
        switch report.severityScore {
        case 80...100: .fatal
        case 60..<80: .warn
        default: .info
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryCard
                explanationCard
                fixesCard
                threadsCard
            }
            .padding(16)
        }
        .background(BlueprintTheme.inkBackground.ignoresSafeArea())
        .navigationTitle(report.processName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: report.formattedExport()) {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
                .accessibilityIdentifier("crash.exportButton")
            }
        }
    }

    private var summaryCard: some View {
        ScopeCard(overline: "Process & Signal") {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(report.processName)\(report.pid.map { " [\($0)]" } ?? "")")
                        .font(BlueprintTheme.sectionTitleFont())
                        .tracking(-0.2)
                        .foregroundStyle(BlueprintTheme.textPrimary)
                        .accessibilityIdentifier("crash.reportHeader")

                    if let osVersion = report.osVersion {
                        Text([osVersion, report.hardwareModel].compactMap { $0 }.joined(separator: " · "))
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(BlueprintTheme.textSecondary)
                    }
                }

                Spacer()

                StatusChip(
                    "\(report.kind.displayName) · \(report.severityLabel)",
                    tone: severityTone
                )
            }

            MeterBar(
                label: "Crash Severity",
                value: Double(report.severityScore),
                maxValue: 100,
                formattedValue: "\(report.severityScore)/100",
                tone: severityTone
            )

            if report.exceptionType != nil || report.terminationReason != nil || report.exceptionCodes != nil {
                VStack(alignment: .leading, spacing: 6) {
                    if let exceptionType = report.exceptionType {
                        metadataRow(label: "Exception", value: exceptionType)
                    }
                    if let exceptionCodes = report.exceptionCodes {
                        metadataRow(label: "Codes", value: exceptionCodes)
                    }
                    if let terminationReason = report.terminationReason {
                        metadataRow(label: "Termination", value: terminationReason)
                    }
                    if let date = report.date {
                        metadataRow(label: "Timestamp", value: date)
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    private var explanationCard: some View {
        ScopeCard(overline: "What Happened") {
            Text(report.kind.explanation)
                .font(.body)
                .foregroundStyle(BlueprintTheme.textPrimary)

            if let desc = report.terminationDescription, !desc.isEmpty {
                TerminalBlock(text: desc)
            }

            if let asi = report.applicationSpecificInfo, !asi.isEmpty {
                OverlineLabel("Application Specific Information")
                    .padding(.top, 4)
                TerminalBlock(text: asi)
            }
        }
    }

    private var fixesCard: some View {
        ScopeCard(overline: "Common Causes & Fixes") {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(report.kind.causesAndFixes.enumerated()), id: \.offset) { idx, fix in
                    HStack(alignment: .top, spacing: 10) {
                        NumberBadge(index: idx + 1)
                        Text(fix)
                            .font(.subheadline)
                            .foregroundStyle(BlueprintTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var threadsCard: some View {
        ScopeCard(overline: "Threads") {
            if let crashed = report.crashedThread {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        OverlineLabel(crashed.headerTitle)
                        Spacer()
                        StatusChip("\(crashed.frames.count) frames", icon: "cpu", tone: .fatal)
                    }

                    threadFrameList(crashed.frames)
                }
            }

            if !report.otherThreads.isEmpty {
                VStack(spacing: 8) {
                    ForEach(report.otherThreads) { thread in
                        DisclosureGroup {
                            threadFrameList(thread.frames)
                                .padding(.top, 6)
                        } label: {
                            HStack {
                                Text(thread.headerTitle)
                                    .font(.system(.caption, design: .monospaced).weight(.medium))
                                    .foregroundStyle(BlueprintTheme.textPrimary)
                                Spacer()
                                Text("\(thread.frames.count) frames")
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundStyle(BlueprintTheme.textSecondary)
                            }
                        }
                        .tint(BlueprintTheme.accentLink)
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    private func threadFrameList(_ frames: [StackFrame]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(frames) { frame in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(String(format: "#%02d", frame.index))
                            .font(.system(.caption2, design: .monospaced).weight(.semibold))
                            .foregroundStyle(BlueprintTheme.textSecondary)
                            .frame(width: 28, alignment: .leading)

                        Text(frame.binary)
                            .font(.system(.caption, design: .monospaced).weight(frame.isAppBinary ? .bold : .regular))
                            .foregroundStyle(frame.isAppBinary ? BlueprintTheme.accentLink : BlueprintTheme.terminalText)

                        Spacer()

                        Text(frame.address)
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(BlueprintTheme.textSecondary)
                    }

                    Text(frame.symbol + (frame.offset.map { " + \($0)" } ?? ""))
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(BlueprintTheme.terminalText)
                        .textSelection(.enabled)

                    HStack(spacing: 8) {
                        if let location = frame.location {
                            Text(location)
                                .font(.system(.caption2, design: .monospaced))
                                .foregroundStyle(BlueprintTheme.textSecondary)
                        }
                        if frame.isSwiftRuntimeTrap {
                            StatusChip("Swift Runtime Trap", icon: "exclamationmark.triangle.fill", tone: .warn)
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                        .fill(BlueprintTheme.terminalBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                        .stroke(
                            frame.isAppBinary ? BlueprintTheme.accentLink.opacity(0.45) : BlueprintTheme.inkHairline,
                            lineWidth: 1
                        )
                )
                .accessibilityElement(children: .combine)
                .accessibilityLabel(frame.accessibilityDescription)
            }
        }
    }

    private func metadataRow(label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(.caption)
                .foregroundStyle(BlueprintTheme.textSecondary)
                .frame(width: 82, alignment: .leading)
            Text(value)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(BlueprintTheme.textPrimary)
                .textSelection(.enabled)
        }
    }
}
