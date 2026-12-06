import SwiftUI

struct PulsantePrimarioStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(isEnabled ? Color.white : Color.black.opacity(0.38))
            .padding(.horizontal, 24)
            .frame(minWidth: 64, minHeight: 40)
            .background(
                Capsule().fill(isEnabled ? Tema.primario : Color.black.opacity(0.12))
            )
            .overlay(Capsule().fill(Color.white.opacity(configuration.isPressed ? 0.12 : 0)))
            .shadow(color: .black.opacity(isEnabled ? 0.25 : 0), radius: 2, y: 1)
    }
}
