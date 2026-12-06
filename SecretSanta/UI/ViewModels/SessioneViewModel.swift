import Foundation
import Observation

/// Stato condiviso di una sessione di sorteggio: partecipanti, esclusioni, abbinamenti, mail già
/// inviate e gruppo salvato a cui la sessione è collegata.
@Observable
final class SessioneViewModel {
    var partecipanti: [Partecipante] = []
    /// Coppie donatore → ricevente escluse dall'utente. Le coppie bloccate di conseguenza non si
    /// salvano: si ricavano da qui (vedi `EsclusioniService.bloccate`).
    var esclusioni: Set<Coppia> = []
    /// Esito dell'ultima estrazione: una coppia donatore → ricevente per ogni partecipante.
    var accoppiamenti: [Coppia] = [] {
        didSet { mailInviate = [] }
    }
    /// Donatori (degli accoppiamenti correnti) la cui mail è già stata inviata:
    /// un nuovo tentativo dopo un errore non rimanda le mail già consegnate.
    var mailInviate: Set<UUID> = []
    var listaAvatar: [String] = AvatarService.nuovaLista()
    /// Gruppo salvato su cui si sta lavorando (nil = gruppo nuovo, non ancora salvato).
    var gruppoCorrente: UUID?
    var politicaRipetizioni: PoliticaRipetizioni = .forte

    private let archivio: ArchivioGruppiRepository

    init(archivio: ArchivioGruppiRepository) {
        self.archivio = archivio
    }

    /// Ogni volta che si parte da "Inizia" la lista dei partecipanti è vuota.
    func ricomincia() {
        partecipanti = []
        esclusioni = []
        accoppiamenti = []
        listaAvatar = AvatarService.nuovaLista()
        gruppoCorrente = nil
        politicaRipetizioni = .forte
    }

    /// Carica un gruppo salvato con le sue esclusioni.
    func carica(_ gruppo: GruppoSalvato) {
        partecipanti = gruppo.partecipanti
        esclusioni = EsclusioniService.ripulisci(gruppo.esclusioni, tra: gruppo.partecipanti)
        accoppiamenti = []
        let usati = Set(gruppo.partecipanti.map(\.avatar))
        listaAvatar = AvatarService.nuovaLista().filter { !usati.contains($0) }
        gruppoCorrente = gruppo.id
        politicaRipetizioni = gruppo.politicaRipetizioni
    }

    /// Penalità storiche del gruppo corrente (vuote per un gruppo nuovo).
    func penalita() -> [Coppia: Double] {
        guard let id = gruppoCorrente, let gruppo = archivio.gruppo(id) else { return [:] }
        return AbbinamentiService.penalitaStorico(gruppo.estrazioni)
    }

    var haStorico: Bool {
        guard let id = gruppoCorrente else { return false }
        return !(archivio.gruppo(id)?.estrazioni.isEmpty ?? true)
    }

    /// Salva partecipanti ed esclusioni correnti nell'archivio.
    func salvaGruppo() {
        guard partecipanti.count > 1 else { return }
        gruppoCorrente = archivio.salva(id: gruppoCorrente, partecipanti: partecipanti,
                                        esclusioni: esclusioni,
                                        politicaRipetizioni: politicaRipetizioni)
    }

    /// Registra nello storico gli abbinamenti correnti (dopo l'invio di tutte le mail).
    func registraEstrazione() {
        salvaGruppo()
        guard let id = gruppoCorrente, !accoppiamenti.isEmpty else { return }
        archivio.aggiungiEstrazione(accoppiamenti, a: id)
    }
}
