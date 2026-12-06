import SwiftUI

/// Elenco dei gruppi online dell'utente nella schermata iniziale.
struct ElencoGruppiOnlineView: View {
    @Environment(GruppiOnlineViewModel.self) private var gruppiOnline
    @Environment(Navigazione.self) private var navigazione

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("i_tuoi_gruppi")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Tema.bianco)
                .padding(.horizontal, 8)
                .padding(.bottom, 6)

            ForEach(gruppiOnline.gruppi) { gruppo in
                riga(gruppo)
            }
        }
    }

    private func riga(_ gruppo: GruppoOnline) -> some View {
        Button {
            navigazione.path.append(.gruppo(gruppo.id))
        } label: {
            HStack(spacing: 16) {
                avatar(gruppo)
                VStack(alignment: .leading, spacing: 2) {
                    TitoloView(gruppo.nome)
                        .lineLimit(1)
                    SottotitoloView(sottotitolo(gruppo))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Tema.grigioSottotitoli)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .padding(.vertical, 4)
    }

    /// Fino a tre avatar sovrapposti: la larghezza riservata è quella esatta di quelli mostrati,
    /// così non invadono il nome del gruppo.
    private func avatar(_ gruppo: GruppoOnline) -> some View {
        let mostrati = gruppo.membri.prefix(3)
        let dimensione: CGFloat = 44
        let sovrapposizione: CGFloat = 18
        let larghezza = dimensione + CGFloat(max(mostrati.count - 1, 0)) * (dimensione - sovrapposizione)
        return HStack(spacing: -sovrapposizione) {
            ForEach(mostrati) { membro in
                AvatarPartecipanteView(partecipante: membro)
            }
        }
        .frame(width: larghezza, alignment: .leading)
    }

    private func sottotitolo(_ gruppo: GruppoOnline) -> String {
        let persone = String(localized: "\(gruppo.membri.count) partecipanti")
        guard let ultima = gruppo.estrattoIl else { return persone }
        let data = ultima.formatted(date: .abbreviated, time: .omitted)
        return persone + " · " + String(localized: "ultima_estrazione \(data)")
    }
}
