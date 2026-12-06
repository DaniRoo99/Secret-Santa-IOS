import Foundation

/// Dove vive il profilo dell'utente loggato: nell'app è `SupabaseProfiloRepository`.
protocol ProfiloRepository {
    /// Il profilo dell'utente loggato. L'id è quello dell'utente; la mail non si modifica.
    func mio() async throws -> Partecipante
    /// Salva nome, cognome, telefono e avatar del profilo.
    func aggiorna(_ profilo: Partecipante) async throws
}
