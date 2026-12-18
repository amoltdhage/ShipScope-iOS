import ShipScopeCore
import SwiftUI
import UniformTypeIdentifiers

@Observable
@MainActor
final class CrashAnalyzerStore {
    var inputText: String = ""
    var isAnalyzing: Bool = false
    var parseError: CrashParseError?
    var activeReport: CrashReport?
    var isShowingReport: Bool = false

    private let parser = CrashLogParser()

    var hasInput: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func analyzeCurrentInput() {
        let raw = inputText
        parseError = nil

        if raw.utf8.count < 32_768 {
            applyParseResult(parser.parse(raw))
            return
        }

        isAnalyzing = true
        Task {
            let result = await Task.detached(priority: .userInitiated) { [parser] in
                parser.parse(raw)
            }.value

            isAnalyzing = false
            applyParseResult(result)
        }
    }

    private func applyParseResult(_ result: Result<CrashReport, CrashParseError>) {
        switch result {
        case let .success(report):
            activeReport = report
            isShowingReport = true
            Haptics.lightImpact()
        case let .failure(error):
            parseError = error
            Haptics.error()
        }
    }

    func loadAndAnalyze(sample: SampleCrashes.Sample) {
        inputText = sample.log
        parseError = nil
        analyzeCurrentInput()
    }

    func clear() {
        inputText = ""
        parseError = nil
    }
}

struct CrashAnalyzerView: View {
    @State private var store = CrashAnalyzerStore()
    @State private var isImportingFile = false
    @State private var importErrorMessage: String?

    @AppStorage("hasDismissedSampleHint") private var hasDismissedSampleHint = false
    @AppStorage("logFontScale") private var logFontScaleRaw: String = LogFontScale.medium.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var logFont: Font {
        (LogFontScale(rawValue: logFontScaleRaw) ?? .medium).font
    }

    private var supportedImportTypes: [UTType] {
        var types: [UTType] = [.plainText, .json, .text]
        if let crashType = UTType(filenameExtension: "crash") {
            types.append(crashType)
        }
        if let ipsType = UTType(filenameExtension: "ips") {
            types.append(ipsType)
        }
        return types
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !hasDismissedSampleHint {
                        sampleHintBanner
                    }

                    inputCard

                    if let error = store.parseError {
                        errorCard(message: error.localizedDescription)
                            .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
                    }

                    if let importErrorMessage {
                        errorCard(message: importErrorMessage)
                    }

                    samplesCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .contentMargins(.bottom, 12, for: .scrollContent)
            .blueprintKeyboardDismissal()
            .background(BlueprintTheme.inkBackground.ignoresSafeArea())
            .blueprintStickyNavigation(title: "Crash Analyzer")
            .toolbar {
                if let report = store.activeReport {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            store.isShowingReport = true
                        } label: {
                            Label("Last: \(report.processName)", systemImage: "doc.text.magnifyingglass")
                                .font(.caption.weight(.medium))
                        }
                        .tint(BlueprintTheme.accentLink)
                    }
                }
            }
            .navigationDestination(isPresented: $store.isShowingReport) {
                if let report = store.activeReport {
                    CrashReportView(report: report)
                }
            }
            .fileImporter(
                isPresented: $isImportingFile,
                allowedContentTypes: supportedImportTypes,
                allowsMultipleSelection: false
            ) { result in
                handleFileImport(result)
            }
        }
    }

    private var sampleHintBanner: some View {
        ScopeCard {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: "terminal")
                    .font(.subheadline)
                    .foregroundStyle(BlueprintTheme.accentLink)
                    .accessibilityHidden(true)

                Text("Pick any sample below for an instant stack-trace diagnosis, or paste a .crash / .ips log.")
                    .font(.caption)
                    .foregroundStyle(BlueprintTheme.textSecondary)

                Spacer(minLength: 4)

                Button {
                    hasDismissedSampleHint = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(BlueprintTheme.textSecondary)
                        .padding(6)
                }
                .accessibilityLabel("Dismiss sample crash hint")
            }
        }
    }

    private var inputCard: some View {
        ScopeCard {
            HStack {
                OverlineLabel("Crash Log")
                Spacer()
                Text("\(store.inputText.count) chars")
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(BlueprintTheme.textSecondary)
            }

            ZStack(alignment: .topLeading) {
                TextEditor(text: $store.inputText)
                    .font(logFont)
                    .foregroundStyle(BlueprintTheme.terminalText)
                    .scrollContentBackground(.hidden)
                    .padding(6)
                    .frame(minHeight: 150, maxHeight: 220)
                    .background(
                        RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                            .fill(BlueprintTheme.terminalBackground)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                            .stroke(BlueprintTheme.inkHairline, lineWidth: 1)
                    )
                    .accessibilityLabel("Crash log input")
                    .accessibilityIdentifier("crash.logEditor")

                if store.inputText.isEmpty {
                    Text("Paste an Apple .crash report or .ips JSON payload…")
                        .font(logFont)
                        .foregroundStyle(BlueprintTheme.textSecondary.opacity(0.75))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 14)
                        .allowsHitTesting(false)
                }
            }

            Button {
                store.analyzeCurrentInput()
            } label: {
                HStack(spacing: 8) {
                    if store.isAnalyzing {
                        ProgressView()
                            .controlSize(.small)
                            .tint(BlueprintTheme.accentSignalText)
                    } else {
                        Image(systemName: "waveform.path.ecg")
                    }
                    Text(store.isAnalyzing ? "Analyzing…" : "Analyze")
                }
            }
            .buttonStyle(BlueprintPrimaryButtonStyle(isEnabled: store.hasInput && !store.isAnalyzing))
            .disabled(!store.hasInput || store.isAnalyzing)
            .accessibilityIdentifier("crash.analyzeButton")

            HStack(spacing: 8) {
                secondaryActionButton(title: "Import", icon: "doc.badge.plus") {
                    isImportingFile = true
                }

                secondaryActionButton(title: "Paste", icon: "doc.on.clipboard") {
                    if let clipboard = UIPasteboard.general.string {
                        store.inputText = clipboard
                        store.parseError = nil
                    }
                }

                secondaryActionButton(title: "Clear", icon: "trash") {
                    store.clear()
                    importErrorMessage = nil
                }
                .disabled(store.inputText.isEmpty && store.parseError == nil)
                .opacity(store.inputText.isEmpty && store.parseError == nil ? 0.5 : 1.0)
            }
        }
    }

    private func secondaryActionButton(
        title: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.medium))
                .foregroundStyle(BlueprintTheme.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                        .fill(BlueprintTheme.inkSurfaceRaised)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                        .stroke(BlueprintTheme.inkHairline, lineWidth: 1)
                )
        }
    }

    private func errorCard(message: String) -> some View {
        ScopeCard {
            VStack(alignment: .leading, spacing: 8) {
                StatusChip("Parse Error", tone: .fatal)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(BlueprintTheme.textPrimary)
            }
        }
    }

    private var samplesCard: some View {
        ScopeCard(overline: "Sample Traces") {
            VStack(spacing: 0) {
                ForEach(Array(SampleCrashes.all.enumerated()), id: \.element.id) { index, sample in
                    Button {
                        store.loadAndAnalyze(sample: sample)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "doc.text")
                                .font(.subheadline)
                                .foregroundStyle(BlueprintTheme.accentLink)
                                .frame(width: 20)
                                .accessibilityHidden(true)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(sample.name)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(BlueprintTheme.textPrimary)
                                Text(sample.subtitle)
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundStyle(BlueprintTheme.textSecondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(BlueprintTheme.textSecondary)
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("crash.sample.\(sample.id)")

                    if index < SampleCrashes.all.count - 1 {
                        Divider()
                            .overlay(BlueprintTheme.inkHairline)
                    }
                }
            }
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        importErrorMessage = nil
        switch result {
        case let .success(urls):
            guard let url = urls.first else { return }
            let didAccess = url.startAccessingSecurityScopedResource()
            defer {
                if didAccess { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let data = try Data(contentsOf: url)
                guard let content = String(data: data, encoding: .utf8) else {
                    importErrorMessage = "The selected file is not valid UTF-8 text."
                    Haptics.error()
                    return
                }
                store.inputText = content
                store.analyzeCurrentInput()
            } catch {
                importErrorMessage = error.localizedDescription
                Haptics.error()
            }
        case let .failure(error):
            importErrorMessage = error.localizedDescription
            Haptics.error()
        }
    }
}
