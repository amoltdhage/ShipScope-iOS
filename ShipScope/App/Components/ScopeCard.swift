import SwiftUI

/// Blueprint surface card with 1pt hairline border and optional uppercase overline header.
struct ScopeCard<Content: View>: View {
    private let overline: String?
    private let content: Content

    init(overline: String? = nil, @ViewBuilder content: () -> Content) {
        self.overline = overline
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let overline {
                OverlineLabel(overline)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(BlueprintTheme.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: BlueprintTheme.cardCornerRadius, style: .continuous)
                .fill(BlueprintTheme.inkSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: BlueprintTheme.cardCornerRadius, style: .continuous)
                .stroke(BlueprintTheme.inkHairline, lineWidth: 1)
        )
    }
}
