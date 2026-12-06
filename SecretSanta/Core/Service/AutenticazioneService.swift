import Foundation

enum ErroreAutenticazione: Error {
    /// L'utente ha chiuso la finestra di accesso senza completarlo.
    case annullato
}

/// Chi gestisce davvero l'accesso: nell'app è `SupabaseAutenticazioneService`, nei test un finto.
protocol AutenticazioneService {
    /// Apre il flusso di accesso con Google e restituisce l'utente a cose fatte.
    func accediConGoogle() async throws -> UtenteAutenticato
    func esci() async throws
    /// Segue lo stato dell'accesso: emette subito l'utente già loggato (o `nil`) e poi ogni cambio.
    func cambiamenti() -> AsyncStream<UtenteAutenticato?>
}
