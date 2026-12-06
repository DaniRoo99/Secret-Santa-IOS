import Foundation
import Observation

/// Stato dell'accesso: chi è loggato e le azioni di login e logout.
@Observable
final class AuthViewModel {
    enum Stato: Equatable {
        /// All'avvio, finché non sappiamo se c'è già una sessione salvata.
        case inCaricamento
        case nonAutenticato
        case autenticato(UtenteAutenticato)
    }

    private(set) var stato: Stato = .inCaricamento
    private(set) var accessoInCorso = false

    private let servizio: AutenticazioneService
    private let center: GestoreOverlay

    init(servizio: AutenticazioneService, center: GestoreOverlay) {
        self.servizio = servizio
        self.center = center
    }

    var utente: UtenteAutenticato? {
        if case .autenticato(let utente) = stato { return utente }
        return nil
    }

    /// Segue i cambi di sessione finché la vista che lo avvia (`.task`) resta in vita.
    func osserva() async {
        for await utente in servizio.cambiamenti() {
            stato = utente.map(Stato.autenticato) ?? .nonAutenticato
        }
    }

    func accediConGoogle() async {
        guard !accessoInCorso else { return }
        accessoInCorso = true
        defer { accessoInCorso = false }
        do {
            stato = .autenticato(try await servizio.accediConGoogle())
        } catch ErroreAutenticazione.annullato {
            // L'utente ha chiuso la finestra: non è un errore da segnalare.
        } catch {
            center.showToast(String(localized: "login_errore"))
        }
    }

    func esci() async {
        do {
            try await servizio.esci()
            stato = .nonAutenticato
        } catch {
            center.showToast(String(localized: "logout_errore"))
        }
    }
}
