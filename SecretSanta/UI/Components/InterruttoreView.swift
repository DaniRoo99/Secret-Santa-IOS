import SwiftUI

struct InterruttoreView: View {
    let isOn: Bool
    let blocked: Bool
    let onChanged: (Bool) -> Void

    private let rossoGrigio = Color(red: 150 / 255, green: 150 / 255, blue: 150 / 255)
    private let grigioScuro = Color(red: 94 / 255, green: 93 / 255, blue: 93 / 255)
    private let grigioBloccato = Color(red: 129 / 255, green: 129 / 255, blue: 129 / 255)
    private let outline = Color(red: 121 / 255, green: 116 / 255, blue: 126 / 255)

    var body: some View {
        let trackColor: Color = isOn
            ? (blocked ? rossoGrigio : Tema.primario)
            : (blocked ? rossoGrigio : grigioScuro)
        let thumbColor: Color = isOn
            ? (blocked ? grigioBloccato : .white)
            : (blocked ? grigioBloccato : outline)

        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(trackColor)
                .overlay(Capsule().stroke(isOn ? Color.clear : outline, lineWidth: 2))
            Circle()
                .fill(thumbColor)
                .frame(width: isOn ? 24 : 16, height: isOn ? 24 : 16)
                .padding(.horizontal, isOn ? 4 : 8)
        }
        .frame(width: 52, height: 32)
        .contentShape(Capsule())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) { onChanged(!isOn) }
        }
    }
}
