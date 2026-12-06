import SwiftUI

struct HomeScreen: View {
    @Environment(Navigazione.self) private var navigazione
    @Environment(AuthViewModel.self) private var auth
    @Environment(GruppiOnlineViewModel.self) private var gruppiOnline

    @State private var creaGruppoVisibile = false
    @State private var nomeNuovoGruppo = ""
    @State private var entraConCodiceVisibile = false
    @State private var codiceInvito = ""

    var body: some View {
        let senzaGruppi = gruppiOnline.gruppi.isEmpty
        ScrollView {
            VStack(spacing: 0) {
                LogoAppView()
                    .padding(.top, senzaGruppi ? 120 : 60)
                Button("crea_gruppo") { creaGruppoVisibile = true }
                    .buttonStyle(PulsantePrimarioStyle())
                    .padding(.top, senzaGruppi ? 48 : 32)
                Button("entra_con_codice") { entraConCodiceVisibile = true }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Tema.bianco)
                    .padding(.horizontal, 24)
                    .frame(minHeight: 40)
                    .overlay(Capsule().stroke(Tema.bianco, lineWidth: 1.5))
                    .padding(.top, 12)

                if !senzaGruppi {
                    ElencoGruppiOnlineView()
                        .padding(.top, 32)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 24)
                }

                if let utente = auth.utente {
                    VStack(spacing: 4) {
                        Text("accesso_come \(utente.mail)")
                            .font(Tema.fontTesto)
                            .foregroundStyle(Tema.bianco.opacity(0.9))
                        Button("profilo") { navigazione.path.append(.profilo) }
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Tema.bianco)
                        Button("esci") { Task { await auth.esci() } }
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Tema.bianco)
                    }
                    .padding(.vertical, 24)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .background(Tema.sfondoScaffold.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task { await gruppiOnline.carica() }
        .refreshable { await gruppiOnline.carica() }
        .alert("crea_gruppo", isPresented: $creaGruppoVisibile) {
            TextField("nome_gruppo", text: $nomeNuovoGruppo)
            Button("cancella", role: .cancel) { nomeNuovoGruppo = "" }
            Button("ok") {
                let nome = nomeNuovoGruppo
                nomeNuovoGruppo = ""
                Task {
                    if let gruppo = await gruppiOnline.crea(nome: nome) {
                        navigazione.path.append(.gruppo(gruppo.id))
                    }
                }
            }
        }
        .alert("entra_con_codice", isPresented: $entraConCodiceVisibile) {
            TextField("codice_invito", text: $codiceInvito)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
            Button("cancella", role: .cancel) { codiceInvito = "" }
            Button("ok") {
                let codice = codiceInvito
                codiceInvito = ""
                Task {
                    if let gruppo = await gruppiOnline.entra(codice: codice) {
                        navigazione.path.append(.gruppo(gruppo.id))
                    }
                }
            }
        }
    }
}
