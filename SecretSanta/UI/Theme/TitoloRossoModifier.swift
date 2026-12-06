import SwiftUI

/// Titolo rosso (19, medium).
struct TitoloRossoModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(Tema.fontTitolo)
            .foregroundStyle(Tema.rossoIconeTextFields)
    }
}

extension View {
    func titoloRosso() -> some View { modifier(TitoloRossoModifier()) }
}
