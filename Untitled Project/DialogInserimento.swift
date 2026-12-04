import SwiftUI

struct DialogInserimento: View {
    @Environment(OverlayCenter.self) private var center
    let partecipante: Partecipante
    let modifica: Bool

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
                    .testoRossoS19W500()
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 15)
                    .padding(.bottom, 8)

                CampoDiTesto(tipoCampo: "nome", text: $txtNome)
                CampoDiTesto(tipoCampo: "cognome", text: $txtCognome)
                CampoDiTesto(tipoCampo: "mail", text: $txtMail)
                CampoDiTesto(tipoCampo: "telefono", text: $txtTelefono)

                HStack(spacing: 8) {
                    Spacer()
                    Button("cancella") {
                        center.closeDialog()
                    }
                    .buttonStyle(DialogTextButtonStyle())
                    Button("ok") {
                        creaPartecipante()
                        center.closeDialog()
                    }
                    .buttonStyle(DialogTextButtonStyle())
                    .disabled(!btnAggiungiActive)
                }
                .padding(5)
            }
            .padding(10)
        }
        .frame(width: 320)
        .background(SsGenericConstant.superficie, in: RoundedRectangle(cornerRadius: 28))
        .shadow(color: .black.opacity(0.3), radius: 12, y: 4)
        .onAppear {
            guard !inizializzato else { return }
            inizializzato = true
            if modifica {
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
        !nome.isEmpty && !cognome.isEmpty && !mail.isEmpty && !telefono.isEmpty && EmailValidator.validate(mail)
    }

    private func creaPartecipante() {
        let part = Partecipante(txtNome, txtCognome, txtMail, txtTelefono, SsGenericConstant.notAssigned)
        partecipante.valorizzaPartecipante(part, modifica: modifica)
    }
}

/// TextButton del tema (testo colore primario).
struct DialogTextButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(isEnabled ? SsGenericConstant.primario : Color.black.opacity(0.38))
            .padding(.horizontal, 12)
            .frame(minHeight: 40)
            .background(Capsule().fill(SsGenericConstant.primario.opacity(configuration.isPressed ? 0.12 : 0)))
    }
}
