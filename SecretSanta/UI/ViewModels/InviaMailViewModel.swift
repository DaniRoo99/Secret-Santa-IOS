import Foundation
import Observation

/// Logica della schermata di invio: spedisce le mail e, se vanno tutte a buon fine, registra
/// l'estrazione nello storico del gruppo e torna alla schermata iniziale.
@Observable
final class InviaMailViewModel {
    private let sessione: SessioneViewModel
    private let navigazione: Navigazione
    private let center: GestoreOverlay
    private let invioMail: InvioMailService

    init(sessione: SessioneViewModel, navigazione: Navigazione, center: GestoreOverlay,
         invioMail: InvioMailService) {
        self.sessione = sessione
        self.navigazione = navigazione
        self.center = center
        self.invioMail = invioMail
    }

    func inviaMail() {
        let sessione = sessione
        let accoppiamenti = sessione.accoppiamenti
        let partecipanti = sessione.partecipanti
        guard !accoppiamenti.isEmpty, !center.isLoading else { return }
        center.isLoading = true
        Task { [self] in
            let tutteInviate = await invioMail.invia(accoppiamenti, tra: partecipanti, giaInviate: sessione.mailInviate) {
                sessione.mailInviate.insert($0)
            }
            center.isLoading = false
            if tutteInviate {
                sessione.registraEstrazione()
                center.showToast("mail_inviate")
                navigazione.path = []
            } else {
                center.showFlushbar(title: "errore_titolo", message: "errore_invio_mail")
            }
        }
    }
}
