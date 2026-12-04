import Foundation
import Observation

/// Dati anagrafici di un partecipante salvato in un gruppo.
struct PartecipanteSalvato: Codable, Hashable, Identifiable {
    var id: UUID
    var nome: String
    var cognome: String
    var mail: String
    var telefono: String
    var avatar: String

    init(_ p: Partecipante) {
        id = p.id
        nome = p.nome
        cognome = p.cognome
        mail = p.mail
        telefono = p.telefono
        avatar = p.avatar
    }

    func partecipante() -> Partecipante {
        Partecipante(nome, cognome, mail, telefono, avatar, id: id)
    }

    /// Stessa semantica di `Partecipante ==`: stessa mail o stesso telefono.
    func corrisponde(a p: Partecipante) -> Bool {
        mail == p.mail || telefono == p.telefono
    }
}

/// Un'estrazione confermata (tutte le mail inviate). Le coppie non vengono mai mostrate
/// nell'app: servono solo per evitare di ripetere gli stessi abbinamenti negli anni.
struct Estrazione: Codable, Hashable, Identifiable {
    var id = UUID()
    var data: Date
    var coppie: [Coppia]
}

struct GruppoSalvato: Codable, Hashable, Identifiable {
    var id = UUID()
    var nome: String
    var partecipanti: [PartecipanteSalvato]
    var esclusioni: [Coppia]
    var estrazioni: [Estrazione] = []
    /// Opzionale per restare compatibili con i file salvati senza questo campo.
    var evitaRipetizioniSalvato: EvitaRipetizioni?
    var modificato = Date()

    var evitaRipetizioni: EvitaRipetizioni { evitaRipetizioniSalvato ?? .forte }

    var ultimaEstrazione: Date? { estrazioni.map(\.data).max() }

    /// Nome predefinito: i primi nomi dei partecipanti, es. "Anna, Marco, Luca +2".
    static func nomePredefinito(_ partecipanti: [Partecipante]) -> String {
        let nomi = partecipanti.prefix(3).map(\.nome).joined(separator: ", ")
        let altri = partecipanti.count - 3
        return altri > 0 ? "\(nomi) +\(altri)" : nomi
    }
}

/// Archivio dei gruppi salvati, persistito come JSON in Application Support.
@Observable
final class ArchivioGruppi {
    private(set) var gruppi: [GruppoSalvato] = []
    private let url: URL?

    /// - Parameter url: file di salvataggio; nil per un archivio solo in memoria (anteprime, test).
    init(url: URL? = ArchivioGruppi.urlPredefinito) {
        self.url = url
        carica()
    }

    static var urlPredefinito: URL? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        else { return nil }
        return dir.appendingPathComponent("gruppi.json")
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
    func salva(id: UUID?, partecipanti: [Partecipante], esclusioni: [Coppia],
               evitaRipetizioni: EvitaRipetizioni) -> UUID {
        let salvati = partecipanti.map(PartecipanteSalvato.init)
        if let id, let i = gruppi.firstIndex(where: { $0.id == id }) {
            gruppi[i].partecipanti = salvati
            gruppi[i].esclusioni = esclusioni
            gruppi[i].evitaRipetizioniSalvato = evitaRipetizioni
            gruppi[i].modificato = Date()
            scrivi()
            return id
        }
        let nuovo = GruppoSalvato(nome: GruppoSalvato.nomePredefinito(partecipanti),
                                  partecipanti: salvati, esclusioni: esclusioni,
                                  evitaRipetizioniSalvato: evitaRipetizioni)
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

    // MARK: Persistenza

    private func carica() {
        guard let url, let data = try? Data(contentsOf: url) else { return }
        do {
            gruppi = try JSONDecoder.archivio.decode([GruppoSalvato].self, from: data)
        } catch {
            #if DEBUG
            print("Archivio gruppi illeggibile: \(error)")
            #endif
        }
    }

    private func scrivi() {
        guard let url else { return }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let data = try JSONEncoder.archivio.encode(gruppi)
            #if os(iOS)
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            #else
            try data.write(to: url, options: [.atomic])
            #endif
        } catch {
            #if DEBUG
            print("Salvataggio gruppi fallito: \(error)")
            #endif
        }
    }
}

private extension JSONEncoder {
    static var archivio: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }
}

private extension JSONDecoder {
    static var archivio: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}
