import SwiftUI

struct EscludiDialog: View {
    @Environment(PartecipantiViewModel.self) private var viewModel
    let partecipante: Partecipante

    @State private var contentHeight: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            Text("escludi_destinatari")
                .titoloRosso()
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 15)
                .padding(.bottom, 10)

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(viewModel.statiDestinatari(di: partecipante)) { destinatario in
                        rigaDestinatario(destinatario)
                    }
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(contentHeight, 520))
        }
        .padding(10)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 28))
        .shadow(color: .black.opacity(0.3), radius: 12, y: 4)
        .padding(10)
    }

    private func rigaDestinatario(_ destinatario: StatoDestinatario) -> some View {
        let ricevente = destinatario.ricevente
        let ammesso = destinatario.stato == .ammesso
        let bloccato = destinatario.stato == .bloccato
        return HStack(spacing: 10) {
            AvatarPartecipanteView(partecipante: ricevente, disabled: !ammesso)
                .frame(width: 44)
            TitoloView("\(ricevente.nome) \(ricevente.cognome)",
                   color: bloccato ? Tema.grigioDisabilitato : nil)
                .frame(maxWidth: .infinity, alignment: .leading)
            InterruttoreView(isOn: ammesso, blocked: bloccato) { value in
                viewModel.cambiaEsclusione(donatore: partecipante, ricevente: ricevente, ammessa: value)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
        .padding(4)
    }
}
