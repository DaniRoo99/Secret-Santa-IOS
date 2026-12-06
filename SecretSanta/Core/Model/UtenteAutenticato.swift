import Foundation

/// L'utente che ha effettuato l'accesso, ridotto ai dati che servono all'app.
/// Nome e cognome possono essere vuoti: dipendono da cosa fornisce il provider di accesso.
nonisolated struct UtenteAutenticato: Equatable, Sendable {
    let id: UUID
    let mail: String
    let nome: String
    let cognome: String
    let avatarURL: URL?
}
