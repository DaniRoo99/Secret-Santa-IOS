import Foundation
import Observation

/// Archivio dei gruppi salvati. Tiene lo stato in memoria e lo affida a un `GruppiStorageRepository`
/// a ogni modifica; non sa dove i dati vengano effettivamente scritti.
@Observable
final class ArchivioGruppiRepository {
    private(set) var gruppi: [GruppoSalvato]
    private let storage: GruppiStorageRepository

    init(storage: GruppiStorageRepository) {
        self.storage = storage
        self.gruppi = storage.carica()
    }

    func gruppo(_ id: UUID) -> GruppoSalvato? {
        gruppi.first { $0.id == id }
    }

    /// Ordinati dal più recente.
    var gruppiOrdinati: [GruppoSalvato] {
        gruppi.sorted { $0.modificato > $1.modificato }
    }

    /// Salva (o aggiorna) partecipanti ed esclusioni di un gruppo e ne restituisce l'id.
    @discardableResult
    func salva(id: UUID?, partecipanti: [Partecipante], esclusioni: Set<Coppia>,
               politicaRipetizioni: PoliticaRipetizioni) -> UUID {
        if let id, let i = gruppi.firstIndex(where: { $0.id == id }) {
            gruppi[i].partecipanti = partecipanti
            gruppi[i].esclusioni = esclusioni
            gruppi[i].politicaRipetizioniSalvata = politicaRipetizioni
            gruppi[i].modificato = Date()
            scrivi()
            return id
        }
        let nuovo = GruppoSalvato(nome: GruppoSalvato.nomePredefinito(partecipanti),
                                  partecipanti: partecipanti, esclusioni: esclusioni,
                                  politicaRipetizioniSalvata: politicaRipetizioni)
        gruppi.append(nuovo)
        scrivi()
        return nuovo.id
    }

    func aggiungiEstrazione(_ coppie: [Coppia], a id: UUID, data: Date = Date()) {
        guard let i = gruppi.firstIndex(where: { $0.id == id }) else { return }
        gruppi[i].estrazioni.append(Estrazione(data: data, coppie: coppie))
        gruppi[i].modificato = data
        scrivi()
    }

    func rinomina(_ id: UUID, _ nome: String) {
        let nome = nome.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nome.isEmpty, let i = gruppi.firstIndex(where: { $0.id == id }) else { return }
        gruppi[i].nome = nome
        scrivi()
    }

    func cancellaStorico(_ id: UUID) {
        guard let i = gruppi.firstIndex(where: { $0.id == id }) else { return }
        gruppi[i].estrazioni = []
        scrivi()
    }

    func elimina(_ id: UUID) {
        gruppi.removeAll { $0.id == id }
        scrivi()
    }

    private func scrivi() {
        storage.salva(gruppi)
    }
}
