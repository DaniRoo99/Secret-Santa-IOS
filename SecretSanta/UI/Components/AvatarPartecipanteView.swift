import SwiftUI

struct AvatarPartecipanteView: View {
    let partecipante: Partecipante
    var disabled: Bool?

    var body: some View {
        if partecipante.avatar == AvatarService.nonAssegnato {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
        } else {
            ZStack {
                Circle().fill(Tema.rossoIconeTextFields)
                    .frame(width: 44, height: 44)
                Circle().fill(Color.white)
                    .frame(width: 40, height: 40)
                Image(partecipante.avatar)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())
                if disabled == true {
                    Circle()
                        .fill(Color.gray.opacity(0.5))
                        .frame(width: 40, height: 40)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }
            .frame(width: 44, height: 44)
        }
    }
}
