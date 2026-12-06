import SwiftUI

struct InserimentoDialog: View {
    @Environment(GestoreOverlay.self) private var center
    /// Il partecipante da modificare; `nil` per aggiungerne uno nuovo.
    let partecipante: Partecipante?
    /// Chiamata con i dati inseriti quando l'utente conferma.
    let conferma: (Partecipante) -> Void

    @State private var txtNome = ""
    @State private var txtCognome = ""
    @State private var txtMail = ""
    @State private var txtTelefono = ""
    @State private var btnAggiungiActive = false
    @State private var inizializzato = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                Text("partecipante")
                    .titoloRosso()
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 15)
                    .padding(.bottom, 8)

                CampoDiTestoView(tipoCampo: "nome", text: $txtNome)
                CampoDiTestoView(tipoCampo: "cognome", text: $txtCognome)
                CampoDiTestoView(tipoCampo: "mail", text: $txtMail)
                CampoDiTestoView(tipoCampo: "telefono", text: $txtTelefono)

                HStack(spacing: 8) {
                    Spacer()
                    Button("cancella") {
                        center.closeDialog()
                    }
                    .buttonStyle(PulsanteTestoStyle())
                    Button("ok") {
                        conferma(partecipanteInserito())
                        center.closeDialog()
                    }
                    .buttonStyle(PulsanteTestoStyle())
                    .disabled(!btnAggiungiActive)
                }
                .padding(5)
            }
            .padding(10)
        }
        .frame(width: 320)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 28))
        .shadow(color: .black.opacity(0.3), radius: 12, y: 4)
        .onAppear {
            guard !inizializzato else { return }
            inizializzato = true
            if let partecipante {
                txtNome = partecipante.nome
                txtCognome = partecipante.cognome
                txtMail = partecipante.mail
                txtTelefono = partecipante.telefono
            }
        }
        // Come nell'originale, lo stato del pulsante si aggiorna solo quando un campo cambia
        .onChange(of: txtNome) { _, _ in aggiornaStato() }
        .onChange(of: txtCognome) { _, _ in aggiornaStato() }
        .onChange(of: txtMail) { _, _ in aggiornaStato() }
        .onChange(of: txtTelefono) { _, _ in aggiornaStato() }
    }

    private func aggiornaStato() {
        btnAggiungiActive = isCampiCompilati(txtNome, txtCognome, txtMail, txtTelefono)
    }

    private func isCampiCompilati(_ nome: String, _ cognome: String, _ mail: String, _ telefono: String) -> Bool {
        !nome.isEmpty && !cognome.isEmpty && !mail.isEmpty && !telefono.isEmpty && ValidazioneMailService.isValida(mail)
    }

    /// Il partecipante con i dati del form: in modifica mantiene id e avatar, altrimenti è nuovo
    /// (l'avatar viene assegnato quando entra nella lista).
    private func partecipanteInserito() -> Partecipante {
        var risultato = partecipante ?? Partecipante("", "", "", "", AvatarService.nonAssegnato)
        risultato.nome = txtNome
        risultato.cognome = txtCognome
        risultato.mail = txtMail
        risultato.telefono = txtTelefono
        return risultato
    }
}
