import Foundation

/// Un gruppo condiviso su Supabase, con i membri entrati tramite il codice invito.
nonisolated struct GruppoOnline: Identifiable, Hashable, Sendable {
    let id: UUID
    var nome: String
    let creatoreId: UUID
    let codiceInvito: String
    var politicaRipetizioni: PoliticaRipetizioni
    /// Data dell'ultima estrazione (nil se il gruppo non ha ancora estratto).
    var estrattoIl: Date?
    /// I membri come `Partecipante`: l'id è quello dell'utente, così esclusioni e abbinamenti
    /// continuano a usare `Coppia` e i servizi esistenti.
    var membri: [Partecipante]

    func creatoDa(_ utente: UUID) -> Bool { creatoreId == utente }
}
