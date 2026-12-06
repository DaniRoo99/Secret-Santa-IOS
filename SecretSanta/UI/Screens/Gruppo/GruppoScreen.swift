import SwiftUI

/// Dettaglio di un gruppo online: codice invito da condividere, esclusioni e membri entrati finora.
struct GruppoScreen: View {
    @Environment(GruppiOnlineViewModel.self) private var gruppiOnline
    @Environment(EsclusioniOnlineViewModel.self) private var esclusioni
    @Environment(EstrazioneOnlineViewModel.self) private var estrazione
    @Environment(AuthViewModel.self) private var auth
    @Environment(Navigazione.self) private var navigazione
    let id: UUID

    @State private var abbinamentoVisibile = false
    @State private var confermaEstrazione = false
    /// Membro di cui il creatore sta guardando le esclusioni.
    @State private var membroConEsclusioni: Partecipante?
    @State private var membroDaRimuovere: Partecipante?
    @State private var confermaEliminazione = false
    @State private var rinominaVisibile = false
    @State private var nuovoNome = ""

    var body: some View {
        ScrollView {
            if let gruppo = gruppiOnline.gruppo(id) {
                let ioCreatore = auth.utente.map { gruppo.creatoDa($0.id) } ?? false
                VStack(alignment: .leading, spacing: 20) {
                    invito(gruppo)
                    if let abbinamento = estrazione.ultimo {
                        tuoAbbinamento(abbinamento, gruppo: gruppo)
                    }
                    mieEsclusioni
                    if ioCreatore {
                        estrazioneCreatore(gruppo)
                    }
                    membri(gruppo, ioCreatore: ioCreatore)
                }
                .padding(16)
            }
        }
        .background(Tema.sfondoScaffold.ignoresSafeArea())
        .task {
            await esclusioni.carica(gruppo: id)
            await estrazione.carica(gruppo: id)
        }
        .refreshable {
            await gruppiOnline.carica()
            await esclusioni.carica(gruppo: id)
            await estrazione.carica(gruppo: id)
        }
        .santaNavBar(title: gruppiOnline.gruppo(id)?.nome ?? "")
        .toolbar {
            // Solo il creatore può rinominare o eliminare il gruppo: le azioni stanno nel menu "…".
            if sonoCreatore {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("rinomina_gruppo", systemImage: "pencil") {
                            nuovoNome = gruppiOnline.gruppo(id)?.nome ?? ""
                            rinominaVisibile = true
                        }
                        Button("elimina_gruppo", systemImage: "trash", role: .destructive) {
                            confermaEliminazione = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundStyle(Tema.bianco)
                    }
                    .accessibilityLabel(Text("altre_azioni"))
                }
            }
        }
        .alert("rinomina_gruppo", isPresented: $rinominaVisibile) {
            TextField("nome_gruppo", text: $nuovoNome)
            Button("cancella", role: .cancel) {}
            Button("ok") {
                Task {
                    guard let gruppo = gruppiOnline.gruppo(id) else { return }
                    _ = await gruppiOnline.rinomina(gruppo, in: nuovoNome)
                }
            }
        }
        .confirmationDialog("elimina_gruppo_online_conferma", isPresented: $confermaEliminazione,
                            titleVisibility: .visible) {
            Button("elimina_gruppo", role: .destructive) {
                Task {
                    guard let gruppo = gruppiOnline.gruppo(id),
                          await gruppiOnline.elimina(gruppo) else { return }
                    navigazione.path = []
                }
            }
        }
    }

    private func invito(_ gruppo: GruppoOnline) -> some View {
        VStack(spacing: 8) {
            Text("codice_invito")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(Tema.grigioSottotitoli)
            Text(gruppo.codiceInvito)
                .font(.system(size: 32, weight: .bold, design: .monospaced))
                .foregroundStyle(Tema.rossoIconeTextFields)
                .textSelection(.enabled)
            Text("invito_spiegazione")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(Tema.grigioSottotitoli)
                .multilineTextAlignment(.center)
            ShareLink(item: String(localized: "invito_messaggio \(gruppo.nome) \(gruppo.codiceInvito)")) {
                Text("condividi_codice")
            }
            .buttonStyle(PulsantePrimarioStyle())
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
    }

    /// A chi l'utente fa il regalo nell'ultima estrazione: resta nascosto finché non lo scopre.
    private func tuoAbbinamento(_ abbinamento: MioAbbinamento, gruppo: GruppoOnline) -> some View {
        let ricevente = gruppo.membri.first { $0.id == abbinamento.ricevente }
        let data = abbinamento.data.formatted(date: .abbreviated, time: .omitted)
        return VStack(spacing: 10) {
            Text("tuo_abbinamento")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Tema.rossoIconeTextFields)
            if abbinamentoVisibile, let ricevente {
                HStack(spacing: 12) {
                    AvatarPartecipanteView(partecipante: ricevente)
                    TitoloView(nomeCompleto(ricevente))
                        .lineLimit(2)
                }
            }
            SottotitoloView(String(localized: "abbinamento_data \(data)"))
            Button(abbinamentoVisibile ? "nascondi" : "scopri_abbinamento") {
                withAnimation { abbinamentoVisibile.toggle() }
            }
            .buttonStyle(PulsantePrimarioStyle())
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
    }

    /// Solo per il creatore: calcola l'estrazione, la salva e manda le mail.
    private func estrazioneCreatore(_ gruppo: GruppoOnline) -> some View {
        let abbastanzaMembri = gruppo.membri.count >= EstrazioneOnlineViewModel.membriMinimi
        let mailMancanti = estrazione.inSospeso?.gruppo == gruppo.id
        return VStack(spacing: 10) {
            Text("estrazione")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Tema.rossoIconeTextFields)
            if !abbastanzaMembri {
                Text("servono_tre_membri")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(Tema.grigioSottotitoli)
                    .multilineTextAlignment(.center)
            }
            Button(gruppo.estrattoIl == nil ? "estrai_e_invia" : "estrai_di_nuovo") {
                confermaEstrazione = true
            }
            .buttonStyle(PulsantePrimarioStyle())
            .disabled(!abbastanzaMembri || estrazione.inCorso)
            if mailMancanti {
                Button("rimanda_mail") {
                    Task { await estrazione.rimandaMail(in: gruppo) }
                }
                .buttonStyle(PulsanteTestoStyle())
                .disabled(estrazione.inCorso)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
        .confirmationDialog("estrai_conferma", isPresented: $confermaEstrazione,
                            titleVisibility: .visible) {
            Button("estrai_e_invia") {
                Task {
                    await esclusioni.carica(gruppo: gruppo.id)
                    await estrazione.estrai(in: gruppo, esclusioni: esclusioni.esclusioni)
                    await gruppiOnline.carica()
                }
            }
        }
    }

    /// Porta alla schermata in cui ognuno indica a chi ha già fatto il regalo.
    private var mieEsclusioni: some View {
        Button {
            navigazione.path.append(.escludi(id))
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "text.badge.xmark")
                    .font(.system(size: 22))
                    .foregroundStyle(Tema.rossoIconeTextFields)
                    .frame(width: 44)
                TitoloView(String(localized: "mie_esclusioni"))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Tema.grigioSottotitoli)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private func membri(_ gruppo: GruppoOnline, ioCreatore: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("membri")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Tema.bianco)
                .padding(.horizontal, 8)
                .padding(.bottom, 6)
            ForEach(gruppo.membri) { membro in
                riga(membro, in: gruppo, ioCreatore: ioCreatore)
            }
        }
        .alert(titoloEsclusioni, isPresented: presentato($membroConEsclusioni),
               presenting: membroConEsclusioni) { _ in
            Button("ok", role: .cancel) {}
        } message: { membro in
            Text(messaggioEsclusioni(di: membro, in: gruppo))
        }
        .confirmationDialog(titoloRimozione, isPresented: presentato($membroDaRimuovere),
                            titleVisibility: .visible, presenting: membroDaRimuovere) { membro in
            Button("rimuovi_membro", role: .destructive) {
                Task {
                    guard await gruppiOnline.rimuoviMembro(membro, da: gruppo) else { return }
                    await esclusioni.carica(gruppo: gruppo.id)
                }
            }
        }
    }

    private func riga(_ membro: Partecipante, in gruppo: GruppoOnline,
                      ioCreatore: Bool) -> some View {
        let creatore = membro.id == gruppo.creatoreId
        let haEsclusioni = !esclusioni.escluse(da: membro, tra: gruppo.membri).isEmpty
        return HStack(spacing: 12) {
            AvatarPartecipanteView(partecipante: membro)
            VStack(alignment: .leading, spacing: 2) {
                TitoloView(nomeCompleto(membro))
                    .lineLimit(1)
                if creatore {
                    SottotitoloView(String(localized: "creatore"))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // Nella card del creatore non ci sono pulsanti: le sue esclusioni sono in "Le tue
            // esclusioni" e lui non può togliersi dal gruppo (può eliminarlo).
            if ioCreatore && !creatore {
                // Il creatore vede le esclusioni degli altri membri e può rimuoverli dal gruppo.
                Button {
                    membroConEsclusioni = membro
                } label: {
                    Image(systemName: "text.badge.xmark")
                        .font(.system(size: 20))
                        .foregroundStyle(Tema.rossoIconeTextFields.opacity(haEsclusioni ? 1 : 0.35))
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("esclusioni_membro"))
                Button {
                    membroDaRimuovere = membro
                } label: {
                    Image(systemName: "person.badge.minus")
                        .font(.system(size: 20))
                        .foregroundStyle(Tema.rossoIconeTextFields)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("rimuovi_membro"))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
        .padding(.vertical, 4)
    }

    private var sonoCreatore: Bool {
        guard let gruppo = gruppiOnline.gruppo(id), let utente = auth.utente else { return false }
        return gruppo.creatoDa(utente.id)
    }

    private var titoloEsclusioni: String {
        membroConEsclusioni.map(nomeCompleto) ?? ""
    }

    private var titoloRimozione: String {
        membroDaRimuovere.map { String(localized: "rimuovi_membro_conferma \(nomeCompleto($0))") } ?? ""
    }

    private func messaggioEsclusioni(di membro: Partecipante, in gruppo: GruppoOnline) -> String {
        let nomi = esclusioni.escluse(da: membro, tra: gruppo.membri)
            .map(nomeCompleto).joined(separator: ", ")
        return nomi.isEmpty ? String(localized: "nessuna_esclusione")
            : String(localized: "non_regala_a \(nomi)")
    }

    private func presentato(_ valore: Binding<Partecipante?>) -> Binding<Bool> {
        Binding(get: { valore.wrappedValue != nil },
                set: { if !$0 { valore.wrappedValue = nil } })
    }

    /// Nome e cognome, o la mail se il profilo non è ancora compilato; "(tu)" per l'utente loggato.
    private func nomeCompleto(_ membro: Partecipante) -> String {
        let nome = [membro.nome, membro.cognome].filter { !$0.isEmpty }.joined(separator: " ")
        let base = nome.isEmpty ? membro.mail : nome
        return membro.id == auth.utente?.id ? base + " (" + String(localized: "tu") + ")" : base
    }
}
