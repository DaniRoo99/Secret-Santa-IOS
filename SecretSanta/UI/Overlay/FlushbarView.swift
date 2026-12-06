import SwiftUI

struct FlushbarView: View {
    let data: GestoreOverlay.FlushData

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "xmark.octagon.fill")
                .font(.system(size: 30))
                .foregroundStyle(Tema.rossoIconeTextFields)
            VStack(alignment: .leading, spacing: 4) {
                Text(LocalizedStringKey(data.title)).titoloRosso()
                Text(LocalizedStringKey(data.message)).testoRosso()
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tema.bianco.ignoresSafeArea(edges: .top))
        .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
    }
}
