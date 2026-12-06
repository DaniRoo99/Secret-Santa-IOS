import SwiftUI

struct ElencoPartecipantiView: View {
    @Environment(PartecipantiViewModel.self) private var viewModel
    let phase: Int

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(viewModel.partecipanti) { partecipante in
                    RigaScorrevoleView(
                        enabled: phase == 1,
                        onEdit: { viewModel.modifica(partecipante) },
                        onDelete: { viewModel.elimina(partecipante) }
                    ) {
                        riga(partecipante)
                    }
                    .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
                    .padding(4)
                }
            }
        }
    }

    private func riga(_ partecipante: Partecipante) -> some View {
        let index = viewModel.partecipanti.firstIndex { $0.id == partecipante.id } ?? 0
        return HStack(spacing: 10) {
            AvatarPartecipanteView(partecipante: partecipante)
                .frame(width: 44)
            VStack(alignment: .leading, spacing: 2) {
                TitoloView("\(partecipante.nome) \(partecipante.cognome)")
                SottotitoloView("\(partecipante.mail) \n\(partecipante.telefono)")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if phase == 1 {
                TestoFinaleView("\(index + 1)")
            } else {
                Image(systemName: "person.fill.xmark")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.black.opacity(0.87))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Tema.superficie)
        .contentShape(Rectangle())
        .onTapGesture {
            if phase == 2 {
                viewModel.apriEsclusioni(di: partecipante)
            }
        }
    }
}
