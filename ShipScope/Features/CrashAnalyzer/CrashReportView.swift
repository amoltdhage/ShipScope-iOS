import ShipScopeCore
import SwiftUI

struct CrashReportView: View {
    let report: CrashReport

    @State private var copiedReport = false

    private var severityTone: StatusTone {
        switch report.severityScore {
        case 80...100: .fatal
        case 60..<80: .warn
        default: .info
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                summaryCard
                explanationCard
                fixesCard
                threadsCard
                rawLogCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
        .contentMargins(.bottom, 12, for: .scrollContent)
        .background(BlueprintTheme.inkBackground.ignoresSafeArea())
        .navigationTitle(report.processName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    UIPasteboard.general.string = report.formattedExport()
                    copiedReport = true
                    Haptics.lightImpact()
                } label: {
                    Label(copiedReport ? "Copied" : "Copy", systemImage: copiedReport ? "checkmark" : "doc.on.doc")
                }
                .tint(BlueprintTheme.accentLink)

                ShareLink(item: report.formattedExport()) {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
                .tint(BlueprintTheme.accentSignal)
                .accessibilityIdentifier("crash.exportButton")
            }
        }
    }

    private var summaryCard: some View {
        ScopeCard(overline: "Process & Signal") {
            HStack(alignment: .top, spacing: 8) {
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

                Spacer(minLength: 4)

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

                    threadFrameList(crashed.frames, isCrashedThread: true)
                }
            }

            if !report.otherThreads.isEmpty {
                VStack(spacing: 8) {
                    ForEach(report.otherThreads) { thread in
                        DisclosureGroup {
                            threadFrameList(thread.frames, isCrashedThread: false)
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

    private var rawLogCard: some View {
        ScopeCard(overline: "Source") {
            DisclosureGroup {
                TerminalBlock(text: report.rawLog, maxHeight: 240)
                    .padding(.top, 8)
            } label: {
                Text("Raw Crash Log")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(BlueprintTheme.textPrimary)
            }
            .tint(BlueprintTheme.accentLink)
        }
    }

    private func threadFrameList(_ frames: [StackFrame], isCrashedThread: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(frames) { frame in
                let stripeColor: Color = if isCrashedThread && frame.index == 0 {
                    BlueprintTheme.statusFatal
                } else if frame.isAppBinary {
                    BlueprintTheme.accentLink
                } else {
                    BlueprintTheme.inkHairline
                }

                HStack(spacing: 0) {
                    Rectangle()
                        .fill(stripeColor)
                        .frame(width: 3)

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
                }
                .background(BlueprintTheme.terminalBackground)
                .clipShape(RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous))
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
