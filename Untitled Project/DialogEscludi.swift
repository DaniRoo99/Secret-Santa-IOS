import SwiftUI

struct DialogEscludi: View {
    @Environment(OverlayCenter.self) private var center
    let partecipante: Partecipante
    let list: [Partecipante]

    @State private var contentHeight: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            Text("escludi_destinatari")
                .testoRossoS19W500()
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 15)
                .padding(.bottom, 10)

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(partecipante.destinatariAmmessi.enumerated()), id: \.offset) { index, _ in
                        generaEscludiListTile(index)
                    }
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(contentHeight, 520))
        }
        .padding(10)
        .background(SsGenericConstant.superficie, in: RoundedRectangle(cornerRadius: 28))
        .shadow(color: .black.opacity(0.3), radius: 12, y: 4)
        .padding(10)
    }

    private func generaEscludiListTile(_ index: Int) -> some View {
        let dest = partecipante.destinatariAmmessi[index]
        let enabled = dest.enabled
        let part = dest.destinatario
        return HStack(spacing: 10) {
            AvatarPartecipante(partecipante: part, disabled: !enabled)
                .frame(width: 44)
            Titolo("\(part.nome) \(part.cognome)",
                   color: dest.blocked ? SsGenericConstant.grigioDisabilitato : nil)
                .frame(maxWidth: .infinity, alignment: .leading)
            MaterialSwitch(isOn: enabled, blocked: dest.blocked) { value in
                cambiaStato(index, value)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(SsGenericConstant.superficie, in: RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
        .padding(4)
    }

    /// Logica dello switch di esclusione, invariata rispetto all'originale.
    private func cambiaStato(_ index: Int, _ value: Bool) {
        let dest = partecipante.destinatariAmmessi[index]
        guard !dest.blocked else { return }
        dest.enabled = value
        if partecipante.destinatariAmmessi.filter({ $0.enabled }).isEmpty {
            center.showFlushbar(title: "attenzione", message: "escludi_unico_destinatario")
            dest.enabled = true
        } else {
            dest.enabled = value
            if checkIfOnlyOneDestinatarioEnabled(partecipante.destinatariAmmessi) {
                if let d = partecipante.destinatariAmmessi.first(where: { $0.enabled }) {
                    bloccaDestinatarioAgliAltriPartecipantiTranneCheAlMio(list, partecipante, d, true)
                    partecipante.ultimoDestinatarioDisponibile = d
                }
            } else if let ultimo = partecipante.ultimoDestinatarioDisponibile {
                unlockDestinatario(list, ultimo)
                partecipante.ultimoDestinatarioDisponibile = nil
            }
        }
    }
}
