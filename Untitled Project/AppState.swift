import SwiftUI
import Observation

enum Route: Hashable {
    case partecipanti
    case esclusioni
    case invia
}

@Observable
final class AppState {
    var path: [Route] = []
    var partecipanti: [Partecipante] = []
    var accoppiamenti: [Partecipante] = [] {
        didSet { mailInviate = [] }
    }
    /// Partecipanti (degli accoppiamenti correnti) la cui mail è già stata inviata:
    /// un nuovo tentativo dopo un errore non rimanda le mail già consegnate.
    var mailInviate: Set<UUID> = []
    var listaAvatar: [String] = AppState.nuovaListaAvatar()
    /// Gruppo salvato su cui si sta lavorando (nil = gruppo nuovo, non ancora salvato).
    var gruppoCorrente: UUID?
    var evitaRipetizioni: EvitaRipetizioni = .forte

    static func nuovaListaAvatar() -> [String] {
        (0..<100).map { "avatar_\($0 + 1)" }
    }

    /// Ogni volta che si parte da "Inizia" la lista dei partecipanti è vuota.
    func ricomincia() {
        partecipanti = []
        accoppiamenti = []
        listaAvatar = AppState.nuovaListaAvatar()
        gruppoCorrente = nil
        evitaRipetizioni = .forte
    }

    /// Carica un gruppo salvato con le sue esclusioni.
    func carica(_ gruppo: GruppoSalvato) {
        let lista = gruppo.partecipanti.map { $0.partecipante() }
        aggiornaDestinatariAmmessi(lista, mantieniEsclusioni: false)
        applicaEsclusioni(gruppo.esclusioni, a: lista)
        partecipanti = lista
        accoppiamenti = []
        let usati = Set(lista.map(\.avatar))
        listaAvatar = AppState.nuovaListaAvatar().filter { !usati.contains($0) }
        gruppoCorrente = gruppo.id
        evitaRipetizioni = gruppo.evitaRipetizioni
    }

    /// Penalità storiche del gruppo corrente (vuote per un gruppo nuovo).
    func penalita(da archivio: ArchivioGruppi) -> [Coppia: Double] {
        guard let id = gruppoCorrente, let gruppo = archivio.gruppo(id) else { return [:] }
        return penalitaStorico(gruppo.estrazioni)
    }

    func haStorico(in archivio: ArchivioGruppi) -> Bool {
        guard let id = gruppoCorrente else { return false }
        return !(archivio.gruppo(id)?.estrazioni.isEmpty ?? true)
    }

    /// Salva partecipanti ed esclusioni correnti nell'archivio.
    func salvaGruppo(in archivio: ArchivioGruppi) {
        guard partecipanti.count > 1 else { return }
        gruppoCorrente = archivio.salva(id: gruppoCorrente, partecipanti: partecipanti,
                                        esclusioni: esclusioniUtente(partecipanti),
                                        evitaRipetizioni: evitaRipetizioni)
    }

    /// Registra nello storico gli abbinamenti correnti (dopo l'invio di tutte le mail).
    func registraEstrazione(in archivio: ArchivioGruppi) {
        salvaGruppo(in: archivio)
        guard let id = gruppoCorrente else { return }
        let coppie = accoppiamenti.compactMap { p in
            p.destinatario.map { Coppia(donatore: p.id, ricevente: $0.id) }
        }
        guard coppie.count == accoppiamenti.count else { return }
        archivio.aggiungiEstrazione(coppie, a: id)
    }
}
