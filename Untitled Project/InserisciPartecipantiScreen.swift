import SwiftUI

/// AppBar rossa con titolo centrato bianco (17, w500).
struct SantaNavBar: ViewModifier {
    let title: String

    func body(content: Content) -> some View {
        content
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.red.opacity(1), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(LocalizedStringKey(title))
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white)
                }
            }
    }
}

extension View {
    func santaNavBar(title: String) -> some View { modifier(SantaNavBar(title: title)) }
}

struct InserisciPartecipantiScreen: View {
    @Environment(AppState.self) private var appState
    @Environment(OverlayCenter.self) private var center
    @Environment(ArchivioGruppi.self) private var archivio
    let phase: Int

    var body: some View {
        ListTilePartecipanti(phase: phase)
            .safeAreaInset(edge: .top, spacing: 0) {
                if phase == 2 && appState.haStorico(in: archivio) {
                    SelettoreRipetizioni()
                }
            }
            .background(SsGenericConstant.sfondoScaffold.ignoresSafeArea())
            .overlay(alignment: .bottomTrailing) {
                if appState.partecipanti.count > 1 {
                    PulsanteVolante(phase: phase)
                        .padding(16)
                        .padding(.bottom, center.snack != nil ? 56 : 0)
                        .animation(.easeOut(duration: 0.25), value: center.snack?.id)
                }
            }
            .santaNavBar(title: phase == 1 ? "partecipanti" : "escludi_destinatari")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { azione }
            }
    }

    @ViewBuilder
    private var azione: some View {
        let partecipanti = appState.partecipanti
        if phase == 1 {
            let pieno = partecipanti.count == SsGenericConstant.numMaxPartecipanti
            Button {
                apriInserimento()
            } label: {
                Image(systemName: "plus")
                    .foregroundStyle(SsGenericConstant.bianco)
                    .opacity(pieno ? 0 : 1)
            }
            .disabled(pieno)
            .accessibilityLabel(Text("aggiungi"))
        } else if areThereEsclusioni(partecipanti) {
            Button {
                aggiornaDestinatariAmmessi(partecipanti, mantieniEsclusioni: false)
            } label: {
                Image(systemName: "text.badge.xmark")
                    .font(.system(size: 22))
                    .foregroundStyle(SsGenericConstant.bianco)
            }
            .accessibilityLabel(Text("elimina_tutte_esclusioni"))
        } else {
            Color.clear.frame(width: 48, height: 1)
        }
    }

    private func apriInserimento() {
        let partecipante = Partecipante.vuoto()
        center.showDialog(.inserimento(partecipante, modifica: false)) {
            guard partecipante.valorizzato else { return }
            if !appState.partecipanti.contains(partecipante) {
                aggiungiPartecipanteAllaLista(partecipante)
            } else {
                center.showFlushbar(title: "attenzione", message: "partecipante_presente")
            }
        }
    }

    private func aggiungiPartecipanteAllaLista(_ part: Partecipante) {
        // prima assegno l'avatar al partecipante e poi lo aggiungo alla lista
        guard let avatar = assegnaAvatarRandom(&appState.listaAvatar) else { return }
        part.avatar = avatar
        appState.partecipanti.append(part)
        aggiornaDestinatariAmmessi(appState.partecipanti)
    }
}

/// Scelta di quanto evitare gli abbinamenti degli anni passati (visibile solo se c'è uno storico).
struct SelettoreRipetizioni: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState
        HStack {
            Label("evita_ripetizioni", systemImage: "clock.arrow.circlepath")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(SsGenericConstant.rossoIconeTextFields)
            Spacer()
            Picker("evita_ripetizioni", selection: $appState.evitaRipetizioni) {
                ForEach(EvitaRipetizioni.allCases) { opzione in
                    Text(opzione.etichetta).tag(opzione)
                }
            }
            .tint(SsGenericConstant.primario)
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .padding(.vertical, 4)
        .background(SsGenericConstant.superficie, in: RoundedRectangle(cornerRadius: 12))
        .padding(4)
    }
}

extension EvitaRipetizioni {
    var etichetta: LocalizedStringKey {
        switch self {
        case .no: "evita_no"
        case .preferibilmente: "evita_preferibilmente"
        case .forte: "evita_forte"
        }
    }
}

struct PulsanteVolante: View {
    @Environment(AppState.self) private var appState
    @Environment(OverlayCenter.self) private var center
    @Environment(ArchivioGruppi.self) private var archivio
    let phase: Int

    var body: some View {
        Button {
            appState.salvaGruppo(in: archivio)
            if phase == 1 {
                appState.path.append(.esclusioni)
            } else if let accoppiamenti = creaAccoppiamenti(appState.partecipanti,
                                                            penalita: appState.penalita(da: archivio),
                                                            evita: appState.evitaRipetizioni) {
                appState.accoppiamenti = accoppiamenti
                appState.path.append(.invia)
            } else {
                center.showFlushbar(title: "attenzione", message: "abbinamento_impossibile")
            }
        } label: {
            Image(systemName: "chevron.right")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(SsGenericConstant.bianco)
                .frame(width: 56, height: 56)
                .background(SsGenericConstant.viola, in: RoundedRectangle(cornerRadius: 16))
                .shadow(color: .black.opacity(0.35), radius: 10, y: 6)
        }
        .buttonStyle(.plain)
    }
}
