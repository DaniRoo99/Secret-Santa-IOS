import SwiftUI

/// Testo rosso (15, regular).
struct TestoRossoModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(Tema.fontTesto)
            .foregroundStyle(Tema.rossoIconeTextFields)
    }
}

extension View {
    func testoRosso() -> some View { modifier(TestoRossoModifier()) }
}
