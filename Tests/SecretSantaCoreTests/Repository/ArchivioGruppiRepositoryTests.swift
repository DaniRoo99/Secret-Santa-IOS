import Foundation
import Testing
@testable import SecretSantaCore

@Suite("Archivio gruppi")
struct ArchivioGruppiRepositoryTests {
    @Test("Ogni modifica viene affidata allo storage e ricaricata da un nuovo archivio")
    func roundTrip() throws {
        let storage = MemoriaGruppiStorageRepository()

        let lista = gruppo(4)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 1)
        let archivio = ArchivioGruppiRepository(storage: storage)
        let id = archivio.salva(id: nil, partecipanti: lista, esclusioni: esclusioni,
                                politicaRipetizioni: .preferibilmente)
        let coppie = [Coppia(donatore: lista[0].id, ricevente: lista[2].id)]
        archivio.aggiungiEstrazione(coppie, a: id)

        let ricaricato = ArchivioGruppiRepository(storage: storage)
        let g = try #require(ricaricato.gruppo(id))
        #expect(g.nome == "Nome0, Nome1, Nome2 +1")
        #expect(g.partecipanti == lista)
        #expect(g.esclusioni == esclusioni)
        #expect(g.politicaRipetizioni == .preferibilmente)
        #expect(g.estrazioni.count == 1)
        #expect(g.estrazioni[0].coppie == coppie)
    }

    @Test("Salvare con lo stesso id aggiorna il gruppo invece di crearne uno nuovo")
    func aggiorna() {
        let archivio = ArchivioGruppiRepository(storage: MemoriaGruppiStorageRepository())
        let lista = gruppo(3)
        let id = archivio.salva(id: nil, partecipanti: lista, esclusioni: [], politicaRipetizioni: .forte)
        let id2 = archivio.salva(id: id, partecipanti: Array(lista.prefix(2)), esclusioni: [],
                                 politicaRipetizioni: .no)
        #expect(id == id2)
        #expect(archivio.gruppi.count == 1)
        #expect(archivio.gruppo(id)?.partecipanti.count == 2)
        #expect(archivio.gruppo(id)?.politicaRipetizioni == .no)
    }

    @Test("Rinomina, cancella storico, elimina")
    func gestione() {
        let archivio = ArchivioGruppiRepository(storage: MemoriaGruppiStorageRepository())
        let lista = gruppo(3)
        let id = archivio.salva(id: nil, partecipanti: lista, esclusioni: [], politicaRipetizioni: .forte)
        archivio.aggiungiEstrazione([], a: id)

        archivio.rinomina(id, "  Famiglia  ")
        #expect(archivio.gruppo(id)?.nome == "Famiglia")
        archivio.rinomina(id, "   ")
        #expect(archivio.gruppo(id)?.nome == "Famiglia")

        archivio.cancellaStorico(id)
        #expect(archivio.gruppo(id)?.estrazioni.isEmpty == true)

        archivio.elimina(id)
        #expect(archivio.gruppi.isEmpty)
    }
}
