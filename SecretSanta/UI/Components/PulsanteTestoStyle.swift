import SwiftUI

/// TextButton del tema (testo colore primario).
struct PulsanteTestoStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(isEnabled ? Tema.primario : Color.black.opacity(0.38))
            .padding(.horizontal, 12)
            .frame(minHeight: 40)
            .background(Capsule().fill(Tema.primario.opacity(configuration.isPressed ? 0.12 : 0)))
    }
}
