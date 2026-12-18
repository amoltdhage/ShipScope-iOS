import ShipScopeCore
import SwiftUI

@Observable
@MainActor
final class NetworkInspectorStore {
    var method: HTTPMethod = .get {
        didSet {
            if method.supportsBody && bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                bodyText = "{\n  \"title\": \"ShipScope probe\",\n  \"completed\": true\n}"
            }
        }
    }
    var urlString: String = "https://jsonplaceholder.typicode.com/todos/1"
    var headers: [HTTPHeaderField] = [
        HTTPHeaderField(name: "Accept", value: "application/json")
    ]
    var bodyText: String = ""
    var activeResponse: NetworkResponse?
    var errorMessage: String?
    var isLoading: Bool = false
    var history = RequestHistoryStore(capacity: 50)

    private let service: any NetworkServiceProtocol

    init(service: any NetworkServiceProtocol = URLSessionNetworkService()) {
        self.service = service
    }

    var hasURL: Bool {
        !urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var currentRequest: NetworkRequest {
        NetworkRequest(
            method: method,
            urlString: urlString,
            headers: headers,
            body: bodyText
        )
    }

    func applyPreset(method: HTTPMethod, url: String) {
        self.method = method
        self.urlString = url
        self.errorMessage = nil
    }

    func send() {
        let request = currentRequest
        errorMessage = nil
        isLoading = true

        Task {
            do {
                let response = try await service.send(request)
                isLoading = false
                activeResponse = response
                history.record(response)
                Haptics.success()
            } catch {
                isLoading = false
                errorMessage = error.localizedDescription
                Haptics.error()
            }
        }
    }

    func replay(_ entry: NetworkResponse) {
        method = entry.request.method
        urlString = entry.request.urlString
        headers = entry.request.headers
        bodyText = entry.request.body
        activeResponse = entry
        errorMessage = nil
    }

    func addHeader() {
        headers.append(HTTPHeaderField(name: "", value: ""))
    }

    func removeHeader(id: UUID) {
        headers.removeAll { $0.id == id }
    }

    func formatRequestJSON() {
        let trimmed = bodyText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let data = trimmed.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data),
              let pretty = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys]),
              let formatted = String(data: pretty, encoding: .utf8) else {
            return
        }
        bodyText = formatted
    }
}

struct NetworkInspectorView: View {
    @State private var store = NetworkInspectorStore()
    @State private var copiedCurl = false
    @State private var copiedBody = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    requestCard

                    if let errorMessage = store.errorMessage {
                        ScopeCard {
                            VStack(alignment: .leading, spacing: 8) {
                                StatusChip("Request Failed", tone: .fatal)
                                Text(errorMessage)
                                    .font(.subheadline)
                                    .foregroundStyle(BlueprintTheme.textPrimary)
                            }
                        }
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
                    }

                    if let response = store.activeResponse {
                        responseCard(response)
                    }

                    historyCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .contentMargins(.bottom, 12, for: .scrollContent)
            .blueprintKeyboardDismissal()
            .background(BlueprintTheme.inkBackground.ignoresSafeArea())
            .blueprintStickyNavigation(title: "Network")
        }
    }

    private var requestCard: some View {
        ScopeCard(overline: "Request") {
            Picker("HTTP Method", selection: $store.method) {
                ForEach(HTTPMethod.allCases) { method in
                    Text(method.rawValue).tag(method)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("HTTP method")

            TextField("https://api.example.com/resource", text: $store.urlString)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(BlueprintTheme.terminalText)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                        .fill(BlueprintTheme.terminalBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                        .stroke(BlueprintTheme.inkHairline, lineWidth: 1)
                )
                .accessibilityLabel("Request URL")
                .accessibilityIdentifier("network.urlField")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    endpointChip("Todo GET", method: .get, url: "https://jsonplaceholder.typicode.com/todos/1")
                    endpointChip("Post JSON", method: .post, url: "https://jsonplaceholder.typicode.com/posts")
                    endpointChip("HTTP 500", method: .get, url: "https://httpstat.us/500")
                }
            }

            DisclosureGroup {
                VStack(spacing: 8) {
                    ForEach($store.headers) { $header in
                        HStack(spacing: 8) {
                            TextField("Header", text: $header.name)
                                .font(.system(.caption, design: .monospaced))
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .padding(8)
                                .background(BlueprintTheme.terminalBackground)
                                .clipShape(RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius))

                            TextField("Value", text: $header.value)
                                .font(.system(.caption, design: .monospaced))
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .padding(8)
                                .background(BlueprintTheme.terminalBackground)
                                .clipShape(RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius))

                            Button {
                                store.removeHeader(id: header.id)
                            } label: {
                                Image(systemName: "minus.circle")
                                    .foregroundStyle(BlueprintTheme.statusFatal)
                            }
                            .accessibilityLabel("Remove header \(header.name)")
                        }
                    }

                    Button {
                        store.addHeader()
                    } label: {
                        Label("Add Header", systemImage: "plus")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(BlueprintTheme.accentLink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.top, 2)
                }
                .padding(.top, 8)
            } label: {
                Text("Headers (\(store.headers.count))")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(BlueprintTheme.textPrimary)
            }
            .tint(BlueprintTheme.accentLink)

            if store.method.supportsBody {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        OverlineLabel("JSON Body")
                        Spacer()
                        Button("Format JSON") {
                            store.formatRequestJSON()
                        }
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(BlueprintTheme.accentLink)
                    }

                    TextEditor(text: $store.bodyText)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(BlueprintTheme.terminalText)
                        .scrollContentBackground(.hidden)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(6)
                        .frame(minHeight: 110)
                        .background(
                            RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                                .fill(BlueprintTheme.terminalBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: BlueprintTheme.chipCornerRadius, style: .continuous)
                                .stroke(BlueprintTheme.inkHairline, lineWidth: 1)
                        )
                        .accessibilityLabel("Request JSON body")
                }
            }

            Button {
                store.send()
            } label: {
                HStack(spacing: 8) {
                    if store.isLoading {
                        ProgressView()
                            .controlSize(.small)
                            .tint(BlueprintTheme.accentSignalText)
                    } else {
                        Image(systemName: "paperplane.fill")
                    }
                    Text(store.isLoading ? "Sending…" : "Send")
                }
            }
            .buttonStyle(BlueprintPrimaryButtonStyle(isEnabled: store.hasURL && !store.isLoading))
            .disabled(!store.hasURL || store.isLoading)
            .accessibilityIdentifier("network.sendButton")
        }
    }

    private func endpointChip(_ title: String, method: HTTPMethod, url: String) -> some View {
        Button {
            store.applyPreset(method: method, url: url)
        } label: {
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(BlueprintTheme.accentLink)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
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

    private func responseCard(_ response: NetworkResponse) -> some View {
        let tone = statusTone(for: response.statusFamily)

        return ScopeCard(overline: "Response") {
            HStack {
                StatusChip(
                    "\(response.statusCode) · \(response.statusFamily.rawValue)",
                    tone: tone
                )
                Spacer()
                Text("\(response.formattedLatency) · \(response.formattedByteSize)")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(BlueprintTheme.textSecondary)

                Button {
                    UIPasteboard.general.string = response.prettyPrintedBody
                    copiedBody = true
                    Haptics.lightImpact()
                } label: {
                    Image(systemName: copiedBody ? "checkmark" : "doc.on.doc")
                        .font(.caption)
                        .foregroundStyle(BlueprintTheme.accentLink)
                }
                .accessibilityLabel("Copy response body")
            }

            TerminalBlock(text: response.prettyPrintedBody, maxHeight: 260)

            DisclosureGroup {
                VStack(alignment: .leading, spacing: 6) {
                    if response.sortedHeaders.isEmpty {
                        Text("No headers returned.")
                            .font(.caption)
                            .foregroundStyle(BlueprintTheme.textSecondary)
                    } else {
                        ForEach(response.sortedHeaders, id: \.key) { item in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.key)
                                    .font(.system(.caption2, design: .monospaced).weight(.semibold))
                                    .foregroundStyle(BlueprintTheme.accentLink)
                                Text(item.value)
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundStyle(BlueprintTheme.textPrimary)
                                    .textSelection(.enabled)
                            }
                            Divider()
                                .overlay(BlueprintTheme.inkHairline)
                        }
                    }
                }
                .padding(.top, 8)
            } label: {
                Text("Headers (\(response.headers.count))")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(BlueprintTheme.textPrimary)
            }
            .tint(BlueprintTheme.accentLink)

            DisclosureGroup {
                VStack(alignment: .leading, spacing: 8) {
                    let curl = response.request.curlEquivalent()
                    TerminalBlock(text: curl)
                    Button {
                        UIPasteboard.general.string = curl
                        copiedCurl = true
                        Haptics.lightImpact()
                    } label: {
                        Label(copiedCurl ? "Copied cURL" : "Copy cURL", systemImage: copiedCurl ? "checkmark" : "doc.on.doc")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(BlueprintTheme.accentLink)
                    }
                }
                .padding(.top, 8)
            } label: {
                Text("cURL Equivalent")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(BlueprintTheme.textPrimary)
            }
            .tint(BlueprintTheme.accentLink)
        }
    }

    private var historyCard: some View {
        ScopeCard(overline: "History (\(store.history.entries.count)/50)") {
            if store.history.entries.isEmpty {
                Text("Sent requests are cached here in memory (up to 50) for one-tap replay.")
                    .font(.caption)
                    .foregroundStyle(BlueprintTheme.textSecondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(store.history.entries.enumerated()), id: \.element.id) { idx, entry in
                        Button {
                            store.replay(entry)
                        } label: {
                            HStack(spacing: 10) {
                                StatusChip(
                                    "\(entry.statusCode)",
                                    tone: statusTone(for: entry.statusFamily)
                                )
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(entry.request.method.rawValue) \(entry.request.urlString)")
                                        .font(.system(.caption, design: .monospaced))
                                        .foregroundStyle(BlueprintTheme.textPrimary)
                                        .lineLimit(1)
                                    Text("\(entry.formattedLatency) · \(entry.formattedByteSize)")
                                        .font(.system(.caption2, design: .monospaced))
                                        .foregroundStyle(BlueprintTheme.textSecondary)
                                }
                                Spacer()
                                Image(systemName: "arrow.uturn.backward")
                                    .font(.caption)
                                    .foregroundStyle(BlueprintTheme.textSecondary)
                                    .accessibilityHidden(true)
                            }
                            .padding(.vertical, 8)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if idx < store.history.entries.count - 1 {
                            Divider()
                                .overlay(BlueprintTheme.inkHairline)
                        }
                    }
                }

                Button("Clear History", role: .destructive) {
                    store.history.clear()
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(BlueprintTheme.statusFatal)
                .padding(.top, 4)
            }
        }
    }

    private func statusTone(for family: StatusFamily) -> StatusTone {
        switch family {
        case .success: .ok
        case .redirection: .warn
        case .clientError, .serverError: .fatal
        case .informational, .unknown: .info
        }
    }
}
