import SwiftUI

struct PulsanteAvantiView: View {
    @Environment(PartecipantiViewModel.self) private var viewModel
    let phase: Int

    var body: some View {
        Button {
            viewModel.avanti(fase: phase)
        } label: {
            Image(systemName: "chevron.right")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Tema.bianco)
                .frame(width: 56, height: 56)
                .background(Tema.viola, in: RoundedRectangle(cornerRadius: 16))
                .shadow(color: .black.opacity(0.35), radius: 10, y: 6)
        }
        .buttonStyle(.plain)
    }
}
