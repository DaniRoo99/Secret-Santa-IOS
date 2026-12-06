import Foundation

/// Dove vivono le estrazioni dei gruppi online: nell'app è `SupabaseEstrazioniOnlineRepository`.
/// Ognuno può leggere solo i propri abbinamenti: nemmeno il creatore vede quelli degli altri.
protocol EstrazioniOnlineRepository {
    /// Salva un'estrazione calcolata dal creatore, che il database verifica prima di accettarla.
    func salva(_ coppie: [Coppia], gruppo: UUID) async throws
    /// Gli abbinamenti dell'utente loggato nel gruppo, dal più recente.
    func mieiAbbinamenti(gruppo: UUID) async throws -> [MioAbbinamento]
}
