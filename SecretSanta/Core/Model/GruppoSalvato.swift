import Foundation

nonisolated struct GruppoSalvato: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    var nome: String
    var partecipanti: [Partecipante]
    var esclusioni: Set<Coppia>
    var estrazioni: [Estrazione] = []
    /// Opzionale per restare compatibili con i file salvati senza questo campo.
    var politicaRipetizioniSalvata: PoliticaRipetizioni?
    var modificato = Date()

    enum CodingKeys: String, CodingKey {
        case id, nome, partecipanti, esclusioni, estrazioni, modificato
        // Nel file il campo conserva il nome storico, per continuare a leggere i gruppi già salvati.
        case politicaRipetizioniSalvata = "evitaRipetizioniSalvato"
    }

    var politicaRipetizioni: PoliticaRipetizioni { politicaRipetizioniSalvata ?? .forte }

    var ultimaEstrazione: Date? { estrazioni.map(\.data).max() }

    /// Nome predefinito: i primi nomi dei partecipanti, es. "Anna, Marco, Luca +2".
    static func nomePredefinito(_ partecipanti: [Partecipante]) -> String {
        let nomi = partecipanti.prefix(3).map(\.nome).joined(separator: ", ")
        let altri = partecipanti.count - 3
        return altri > 0 ? "\(nomi) +\(altri)" : nomi
    }
}
