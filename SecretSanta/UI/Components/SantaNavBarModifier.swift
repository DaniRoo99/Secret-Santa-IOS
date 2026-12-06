import SwiftUI

/// AppBar rossa con titolo centrato bianco (17, w500).
struct SantaNavBarModifier: ViewModifier {
    let title: String

    func body(content: Content) -> some View {
        content
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.red.opacity(1), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(LocalizedStringKey(title))
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white)
                }
            }
    }
}

extension View {
    func santaNavBar(title: String) -> some View { modifier(SantaNavBarModifier(title: title)) }
}
