import SwiftUI

/// Le esclusioni dell'utente loggato in un gruppo: le persone a cui ha già fatto il regalo in
/// passato e a cui quindi non vuole essere abbinato.
struct EscludiScreen: View {
    @Environment(GruppiOnlineViewModel.self) private var gruppiOnline
    @Environment(EsclusioniOnlineViewModel.self) private var esclusioni
    @Environment(EstrazioneOnlineViewModel.self) private var estrazione
    @Environment(AuthViewModel.self) private var auth
    let id: UUID

    var body: some View {
        ScrollView {
            if let gruppo = gruppiOnline.gruppo(id),
               let io = gruppo.membri.first(where: { $0.id == auth.utente?.id }) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("mie_esclusioni_spiegazione")
                        .font(Tema.fontTesto)
                        .foregroundStyle(Tema.bianco)
                        .padding(.horizontal, 8)
                    let stati = esclusioni.stati(di: io, tra: gruppo.membri)
                    if stati.isEmpty {
                        Text("servono_altri_membri")
                            .font(Tema.fontTesto)
                            .foregroundStyle(Tema.bianco.opacity(0.9))
                            .padding(.horizontal, 8)
                    }
                    // Chi mi è stato abbinato nelle estrazioni passate e non ho ancora escluso.
                    let daEscludere = stati.filter {
                        $0.stato == .ammesso && estrazione.riceventiPassati.contains($0.ricevente.id)
                    }
                    if !daEscludere.isEmpty {
                        Button("escludi_gia_abbinati") {
                            Task {
                                await esclusioni.escludiGiaAbbinati(
                                    estrazione.riceventiPassati, donatore: io, in: gruppo)
                            }
                        }
                        .buttonStyle(PulsantePrimarioStyle())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                    }
                    ForEach(stati) { destinatario in
                        riga(destinatario, io: io, gruppo: gruppo)
                    }
                }
                .padding(12)
            }
        }
        .background(Tema.sfondoScaffold.ignoresSafeArea())
        .task {
            await esclusioni.carica(gruppo: id)
            await estrazione.carica(gruppo: id)
        }
        .santaNavBar(title: "mie_esclusioni")
    }

    private func riga(_ destinatario: StatoDestinatario, io: Partecipante,
                      gruppo: GruppoOnline) -> some View {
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
                Task {
                    await esclusioni.cambia(donatore: io, ricevente: ricevente, ammessa: value,
                                            in: gruppo)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
        .padding(.vertical, 2)
    }
}
