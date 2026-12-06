import Foundation

/// Supporto su cui vengono letti e scritti i gruppi salvati. `ArchivioGruppiRepository` non sa se
/// i dati stiano in un file JSON o in memoria: lo decide chi lo crea, passandogli l'implementazione
/// (così nei test si usa quella in memoria).
protocol GruppiStorageRepository {
    /// Tutti i gruppi salvati; vuoto se non c'è nulla o se i dati non sono leggibili.
    func carica() -> [GruppoSalvato]
    func salva(_ gruppi: [GruppoSalvato])
}

/// Storage solo in memoria, per test e anteprime.
final class MemoriaGruppiStorageRepository: GruppiStorageRepository {
    private(set) var gruppi: [GruppoSalvato]

    init(_ gruppi: [GruppoSalvato] = []) {
        self.gruppi = gruppi
    }

    func carica() -> [GruppoSalvato] { gruppi }

    func salva(_ gruppi: [GruppoSalvato]) {
        self.gruppi = gruppi
    }
}
