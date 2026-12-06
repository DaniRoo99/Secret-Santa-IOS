import Foundation

/// Chi spedisce davvero le mail: nell'app è `EmailJSMailSenderService`, nei test un sender finto.
protocol MailSenderService {
    /// Spedisce la mail che comunica a `mittente` a chi deve fare il regalo.
    /// Restituisce true solo se la mail è stata consegnata.
    func invia(mittente: String, mailMittente: String, destinatario: String) async -> Bool
}

/// Invia a ogni partecipante la mail con il nome della persona a cui deve fare il regalo.
final class InvioMailService {
    private let sender: MailSenderService

    init(sender: MailSenderService) {
        self.sender = sender
    }

    /// Spedisce le mail in ordine, saltando quelle già consegnate (`giaInviate`), e si ferma alla
    /// prima che fallisce. `dopoOgniInvio` riceve l'id del donatore a ogni consegna riuscita, così
    /// un nuovo tentativo dopo un errore non rimanda le mail già partite.
    /// Restituisce true se tutte le mail sono state consegnate.
    func invia(_ accoppiamenti: [Coppia],
               tra partecipanti: [Partecipante],
               giaInviate: Set<UUID>,
               dopoOgniInvio: (UUID) -> Void) async -> Bool {
        let perId = Dictionary(uniqueKeysWithValues: partecipanti.map { ($0.id, $0) })
        for coppia in accoppiamenti where !giaInviate.contains(coppia.donatore) {
            guard let donatore = perId[coppia.donatore], let ricevente = perId[coppia.ricevente] else {
                return false
            }
            let consegnata = await sender.invia(
                mittente: donatore.nome,
                mailMittente: donatore.mail,
                destinatario: "\(ricevente.nome) \(ricevente.cognome)")
            guard consegnata else { return false }
            dopoOgniInvio(donatore.id)
        }
        return true
    }
}
