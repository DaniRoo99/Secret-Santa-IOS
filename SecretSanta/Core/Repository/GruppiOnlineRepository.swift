import Foundation

enum ErroreGruppi: Error {
    /// Nessun gruppo corrisponde al codice invito inserito.
    case codiceNonValido
}

/// Dove vivono i gruppi condivisi: nell'app è `SupabaseGruppiOnlineRepository`, nei test uno finto.
protocol GruppiOnlineRepository {
    /// I gruppi di cui l'utente fa parte, dal più recente.
    func mieiGruppi() async throws -> [GruppoOnline]
    /// Crea un gruppo di cui l'utente è creatore e primo membro.
    func creaGruppo(nome: String) async throws -> GruppoOnline
    /// Entra in un gruppo con il suo codice invito.
    func entra(codice: String) async throws -> GruppoOnline
    /// Cambia il nome del gruppo (lo può fare il creatore).
    func rinomina(gruppo: UUID, nome: String) async throws
    /// Toglie un membro dal gruppo (lo può fare il creatore); le sue esclusioni vanno via con lui.
    func rimuoviMembro(_ utente: UUID, da gruppo: UUID) async throws
    /// Elimina il gruppo e tutto ciò che lo riguarda: membri, esclusioni, estrazioni e abbinamenti.
    func elimina(gruppo: UUID) async throws
}

enum ErroreEliminazione: Error {
    /// Il database non ha eliminato nulla: l'utente non ha i permessi (non è il creatore).
    case nessunaRigaEliminata
}
