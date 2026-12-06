import SwiftUI

/// Elenco dei gruppi salvati nella schermata iniziale.
struct ElencoGruppiView: View {
    @Environment(SessioneViewModel.self) private var sessione
    @Environment(Navigazione.self) private var navigazione
    @Environment(ArchivioGruppiRepository.self) private var archivio

    @State private var daRinominare: GruppoSalvato?
    @State private var nuovoNome = ""
    @State private var daEliminare: GruppoSalvato?
    @State private var storicoDaCancellare: GruppoSalvato?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("i_tuoi_gruppi")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Tema.bianco)
                .padding(.horizontal, 8)
                .padding(.bottom, 6)

            ForEach(archivio.gruppiOrdinati) { gruppo in
                riga(gruppo)
            }
        }
        .alert("rinomina_gruppo", isPresented: presentato($daRinominare)) {
            TextField("nome_gruppo", text: $nuovoNome)
            Button("cancella", role: .cancel) {}
            Button("ok") {
                if let gruppo = daRinominare { archivio.rinomina(gruppo.id, nuovoNome) }
            }
        }
        .confirmationDialog("elimina_gruppo_conferma", isPresented: presentato($daEliminare),
                            titleVisibility: .visible) {
            Button("elimina", role: .destructive) {
                if let gruppo = daEliminare { archivio.elimina(gruppo.id) }
            }
        }
        .confirmationDialog("cancella_storico_conferma", isPresented: presentato($storicoDaCancellare),
                            titleVisibility: .visible) {
            Button("cancella_storico", role: .destructive) {
                if let gruppo = storicoDaCancellare { archivio.cancellaStorico(gruppo.id) }
            }
        } message: {
            Text("cancella_storico_spiegazione")
        }
    }

    private func riga(_ gruppo: GruppoSalvato) -> some View {
        Button {
            sessione.carica(gruppo)
            navigazione.path.append(.partecipanti)
        } label: {
            HStack(spacing: 12) {
                avatars(gruppo)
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
        .contextMenu {
            Button("rinomina", systemImage: "pencil") {
                nuovoNome = gruppo.nome
                daRinominare = gruppo
            }
            if !gruppo.estrazioni.isEmpty {
                Button("cancella_storico", systemImage: "clock.badge.xmark") {
                    storicoDaCancellare = gruppo
                }
            }
            Button("elimina", systemImage: "trash", role: .destructive) {
                daEliminare = gruppo
            }
        }
    }

    private func avatars(_ gruppo: GruppoSalvato) -> some View {
        HStack(spacing: -18) {
            ForEach(gruppo.partecipanti.prefix(3)) { p in
                AvatarPartecipanteView(partecipante: p)
            }
        }
        .frame(width: 80, alignment: .leading)
    }

    private func sottotitolo(_ gruppo: GruppoSalvato) -> String {
        let persone = String(localized: "\(gruppo.partecipanti.count) partecipanti")
        guard let ultima = gruppo.ultimaEstrazione else { return persone }
        let data = ultima.formatted(date: .abbreviated, time: .omitted)
        return persone + " · " + String(localized: "ultima_estrazione \(data)")
    }

    private func presentato(_ valore: Binding<GruppoSalvato?>) -> Binding<Bool> {
        Binding(get: { valore.wrappedValue != nil },
                set: { if !$0 { valore.wrappedValue = nil } })
    }
}
