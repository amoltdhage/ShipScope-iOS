import SwiftUI

extension View {
    /// Adds interactive scroll-to-dismiss and a compact keyboard Done bar for text inputs.
    func blueprintKeyboardDismissal() -> some View {
        self
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil,
                            from: nil,
                            for: nil
                        )
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(BlueprintTheme.accentLink)
                }
            }
    }
}
