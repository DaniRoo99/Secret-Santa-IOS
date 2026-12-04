import SwiftUI

struct InviaMailScreen: View {
    @Environment(AppState.self) private var appState
    @Environment(OverlayCenter.self) private var center

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                LogoApp()
                    .padding(.top, 80)
                Button("invia_mail") {
                    inviaMail()
                }
                .buttonStyle(ElevatedButtonStyle())
                .padding(.top, 40)
                Button("invia_whatsapp") {}
                    .buttonStyle(ElevatedButtonStyle())
                    .disabled(true)
                    .padding(.top, 20)
            }
            .frame(maxWidth: .infinity)
        }
        .background(SsGenericConstant.sfondoScaffold.ignoresSafeArea())
        .santaNavBar(title: "invia")
    }

    private func inviaMail() {
        let appState = appState
        let center = center
        let accoppiamenti = appState.accoppiamenti
        center.isLoading = true
        Task {
            for partecipante in accoppiamenti {
                let destinatario = "\(partecipante.destinatario?.nome ?? "null") \(partecipante.destinatario?.cognome ?? "null")"
                var statusCode = -1
                do {
                    statusCode = try await MailUtils.sendEmail(
                        mittenteRegalo: partecipante.nome,
                        mailMittenteRegalo: partecipante.mail,
                        destinatarioRegalo: destinatario)
                } catch {
                    #if DEBUG
                    print("EmailJS errore di rete: \(error)")
                    #endif
                }
                if statusCode != 200 {
                    center.showFlushbar(title: "Ops... Qualcosa è andato storto.", message: "errore_invio_mail")
                    break
                } else {
                    center.isLoading = false
                    center.showToast("Le email sono state inviate correttamente")
                    appState.path = []
                }
            }
            center.isLoading = false
        }
    }
}
