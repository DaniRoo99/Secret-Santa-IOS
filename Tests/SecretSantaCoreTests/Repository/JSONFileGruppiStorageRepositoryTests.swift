import Foundation
import Testing
@testable import SecretSantaCore

@Suite("Storage JSON su file")
struct JSONFileGruppiStorageRepositoryTests {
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
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 1)
        let archivio = ArchivioGruppiRepository(storage: JSONFileGruppiStorageRepository(url: url))
        let id = archivio.salva(id: nil, partecipanti: lista, esclusioni: esclusioni,
                                politicaRipetizioni: .preferibilmente)
        let coppie = [Coppia(donatore: lista[0].id, ricevente: lista[2].id)]
        archivio.aggiungiEstrazione(coppie, a: id)

        let ricaricato = ArchivioGruppiRepository(storage: JSONFileGruppiStorageRepository(url: url))
        let g = try #require(ricaricato.gruppo(id))
        #expect(g.nome == "Nome0, Nome1, Nome2 +1")
        #expect(g.partecipanti == lista)
        #expect(g.esclusioni == esclusioni)
        #expect(g.politicaRipetizioni == .preferibilmente)
        #expect(g.estrazioni.count == 1)
        #expect(g.estrazioni[0].coppie == coppie)
    }

    @Test("Un file senza il campo politicaRipetizioni si legge con il valore predefinito")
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
        let gruppi = JSONFileGruppiStorageRepository(url: url).carica()
        #expect(gruppi.count == 1)
        #expect(gruppi[0].politicaRipetizioni == .forte)
    }

    @Test("Un file corrotto non fa crashare l'app")
    func fileCorrotto() throws {
        let url = fileTemporaneo()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try Data("non è json".utf8).write(to: url)
        #expect(JSONFileGruppiStorageRepository(url: url).carica().isEmpty)
    }

    @Test("Senza file né cartella dati non si legge e non si scrive nulla")
    func senzaUrl() {
        let storage = JSONFileGruppiStorageRepository(url: nil)
        storage.salva([])
        #expect(storage.carica().isEmpty)
    }

    @Test("Nel file il campo conserva il nome storico, così i gruppi già salvati si leggono ancora")
    func nomeStoricoDelCampo() throws {
        let url = fileTemporaneo()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let json = """
        [{"id":"\(UUID().uuidString)","nome":"Vecchio","partecipanti":[],"esclusioni":[],
          "estrazioni":[],"evitaRipetizioniSalvato":"preferibilmente","modificato":"2025-12-01T10:00:00Z"}]
        """
        try Data(json.utf8).write(to: url)

        let storage = JSONFileGruppiStorageRepository(url: url)
        let gruppi = storage.carica()
        #expect(gruppi[0].politicaRipetizioni == .preferibilmente)

        storage.salva(gruppi)
        let riscritto = try String(contentsOf: url, encoding: .utf8)
        #expect(riscritto.contains("\"evitaRipetizioniSalvato\""))
        #expect(!riscritto.contains("politicaRipetizioniSalvata"))
    }

    @Test("Un gruppo scritto dalla versione precedente (partecipanti ed esclusioni) si legge ancora")
    func formatoPrecedente() throws {
        let url = fileTemporaneo()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let a = UUID(), b = UUID(), c = UUID()
        let json = """
        [{"id":"\(UUID().uuidString)","nome":"Famiglia",
          "partecipanti":[
            {"id":"\(a.uuidString)","nome":"Anna","cognome":"Rossi","mail":"anna@example.com","telefono":"3331111111","avatar":"avatar_3"},
            {"id":"\(b.uuidString)","nome":"Marco","cognome":"Bianchi","mail":"marco@example.com","telefono":"3332222222","avatar":"avatar_7"},
            {"id":"\(c.uuidString)","nome":"Luca","cognome":"Verdi","mail":"luca@example.com","telefono":"3333333333","avatar":"avatar_9"}],
          "esclusioni":[{"donatore":"\(a.uuidString)","ricevente":"\(b.uuidString)"}],
          "estrazioni":[],"evitaRipetizioniSalvato":"forte","modificato":"2025-12-01T10:00:00Z"}]
        """
        try Data(json.utf8).write(to: url)

        let gruppo = try #require(JSONFileGruppiStorageRepository(url: url).carica().first)
        #expect(gruppo.partecipanti.map(\.nome) == ["Anna", "Marco", "Luca"])
        #expect(gruppo.partecipanti[0] == Partecipante("Anna", "Rossi", "anna@example.com", "3331111111", "avatar_3", id: a))
        #expect(gruppo.esclusioni == [Coppia(donatore: a, ricevente: b)])
    }
}
