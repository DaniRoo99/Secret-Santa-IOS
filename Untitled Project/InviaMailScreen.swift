import SwiftUI

struct InviaMailScreen: View {
    @Environment(AppState.self) private var appState
    @Environment(OverlayCenter.self) private var center
    @Environment(ArchivioGruppi.self) private var archivio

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
        let archivio = archivio
        let accoppiamenti = appState.accoppiamenti
        guard !accoppiamenti.isEmpty, !center.isLoading else { return }
        center.isLoading = true
        Task {
            var tutteInviate = true
            for partecipante in accoppiamenti where !appState.mailInviate.contains(partecipante.id) {
                guard let dest = partecipante.destinatario else {
                    tutteInviate = false
                    break
                }
                let statusCode: Int
                do {
                    statusCode = try await MailUtils.sendEmail(
                        mittenteRegalo: partecipante.nome,
                        mailMittenteRegalo: partecipante.mail,
                        destinatarioRegalo: "\(dest.nome) \(dest.cognome)")
                } catch {
                    #if DEBUG
                    print("EmailJS errore di rete: \(error)")
                    #endif
                    statusCode = -1
                }
                if statusCode != 200 {
                    tutteInviate = false
                    break
                }
                appState.mailInviate.insert(partecipante.id)
            }
            center.isLoading = false
            if tutteInviate {
                appState.registraEstrazione(in: archivio)
                center.showToast("mail_inviate")
                appState.path = []
            } else {
                center.showFlushbar(title: "errore_titolo", message: "errore_invio_mail")
            }
        }
    }
}
