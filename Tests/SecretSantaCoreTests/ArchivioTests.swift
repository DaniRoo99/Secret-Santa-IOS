import Foundation
import Testing
@testable import SecretSantaCore

@Suite("Archivio gruppi")
struct ArchivioTests {
    private func fileTemporaneo() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("secret-santa-tests-\(UUID().uuidString)")
            .appendingPathComponent("gruppi.json")
    }

    @Test("Salvataggio e ricaricamento da disco")
    func roundTrip() throws {
        let url = fileTemporaneo()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let lista = gruppo(4)
        escludi(lista, 0, 1)
        let archivio = ArchivioGruppi(url: url)
        let id = archivio.salva(id: nil, partecipanti: lista, esclusioni: esclusioniUtente(lista),
                                evitaRipetizioni: .preferibilmente)
        let coppie = [Coppia(donatore: lista[0].id, ricevente: lista[2].id)]
        archivio.aggiungiEstrazione(coppie, a: id)

        let ricaricato = ArchivioGruppi(url: url)
        let g = try #require(ricaricato.gruppo(id))
        #expect(g.nome == "Nome0, Nome1, Nome2 +1")
        #expect(g.partecipanti.map(\.id) == lista.map(\.id))
        #expect(g.partecipanti.map(\.mail) == lista.map(\.mail))
        #expect(g.esclusioni == esclusioniUtente(lista))
        #expect(g.evitaRipetizioni == .preferibilmente)
        #expect(g.estrazioni.count == 1)
        #expect(g.estrazioni[0].coppie == coppie)
    }

    @Test("Salvare con lo stesso id aggiorna il gruppo invece di crearne uno nuovo")
    func aggiorna() {
        let archivio = ArchivioGruppi(url: nil)
        let lista = gruppo(3)
        let id = archivio.salva(id: nil, partecipanti: lista, esclusioni: [], evitaRipetizioni: .forte)
        let id2 = archivio.salva(id: id, partecipanti: Array(lista.prefix(2)), esclusioni: [],
                                 evitaRipetizioni: .no)
        #expect(id == id2)
        #expect(archivio.gruppi.count == 1)
        #expect(archivio.gruppo(id)?.partecipanti.count == 2)
        #expect(archivio.gruppo(id)?.evitaRipetizioni == .no)
    }

    @Test("Rinomina, cancella storico, elimina")
    func gestione() {
        let archivio = ArchivioGruppi(url: nil)
        let lista = gruppo(3)
        let id = archivio.salva(id: nil, partecipanti: lista, esclusioni: [], evitaRipetizioni: .forte)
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

    @Test("Un file senza il campo evitaRipetizioni si legge con il valore predefinito")
    func compatibilitaFileVecchi() throws {
        let url = fileTemporaneo()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let json = """
        [{"id":"\(UUID().uuidString)","nome":"Vecchio","partecipanti":[],"esclusioni":[],
          "estrazioni":[],"modificato":"2025-12-01T10:00:00Z"}]
        """
        try Data(json.utf8).write(to: url)
        let archivio = ArchivioGruppi(url: url)
        #expect(archivio.gruppi.count == 1)
        #expect(archivio.gruppi[0].evitaRipetizioni == .forte)
    }

    @Test("Un file corrotto non fa crashare l'app")
    func fileCorrotto() throws {
        let url = fileTemporaneo()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try Data("non è json".utf8).write(to: url)
        #expect(ArchivioGruppi(url: url).gruppi.isEmpty)
    }
}
