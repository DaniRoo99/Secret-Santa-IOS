import Foundation

/// Salva i gruppi come JSON in un file (di default in Application Support). Qui vivono tutti i
/// dettagli di piattaforma: percorso, codifica delle date, protezione del file.
final class JSONFileGruppiStorageRepository: GruppiStorageRepository {
    private let url: URL?

    /// - Parameter url: file di salvataggio; nil se la cartella dati non è disponibile
    ///   (in quel caso non si legge né si scrive nulla).
    init(url: URL? = JSONFileGruppiStorageRepository.urlPredefinito) {
        self.url = url
    }

    static var urlPredefinito: URL? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        else { return nil }
        return dir.appendingPathComponent("gruppi.json")
    }

    func carica() -> [GruppoSalvato] {
        guard let url, let data = try? Data(contentsOf: url) else { return [] }
        do {
            return try JSONDecoder.archivio.decode([GruppoSalvato].self, from: data)
        } catch {
            #if DEBUG
            print("Archivio gruppi illeggibile: \(error)")
            #endif
            return []
        }
    }

    func salva(_ gruppi: [GruppoSalvato]) {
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
