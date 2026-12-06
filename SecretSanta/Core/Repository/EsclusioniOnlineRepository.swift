import Foundation

/// Dove vivono le esclusioni dei gruppi online: nell'app è `SupabaseEsclusioniOnlineRepository`.
/// Ognuno scrive solo le proprie; in lettura il database restituisce le proprie e, al creatore
/// del gruppo, quelle di tutti.
protocol EsclusioniOnlineRepository {
    func esclusioni(gruppo: UUID) async throws -> Set<Coppia>
    func aggiungi(_ coppia: Coppia, gruppo: UUID) async throws
    func rimuovi(_ coppia: Coppia, gruppo: UUID) async throws
}
