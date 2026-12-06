import Foundation
import Observation
import OSLog

/// Le esclusioni del gruppo online aperto: per un membro le sue, per il creatore quelle di tutti.
@Observable
final class EsclusioniOnlineViewModel {
    private(set) var esclusioni: Set<Coppia> = []

    private let repository: EsclusioniOnlineRepository
    private let center: GestoreOverlay
    private let log = Logger(subsystem: "com.roo.secretsanta", category: "esclusioni")
    private var gruppoCorrente: UUID?

    init(repository: EsclusioniOnlineRepository, center: GestoreOverlay) {
        self.repository = repository
        self.center = center
    }

    func carica(gruppo: UUID) async {
        // Cambiando gruppo non si mostrano, nemmeno per un istante, le esclusioni del precedente.
        if gruppoCorrente != gruppo { esclusioni = [] }
        gruppoCorrente = gruppo
        do {
            esclusioni = try await repository.esclusioni(gruppo: gruppo)
        } catch {
            log.error("Caricamento esclusioni fallito: \(String(describing: error))")
            center.showToast(String(localized: "gruppi_errore"))
        }
    }

    /// Chiamato al logout, così il prossimo utente non vede le esclusioni del precedente.
    func svuota() {
        esclusioni = []
        gruppoCorrente = nil
    }

    func stati(di donatore: Partecipante, tra membri: [Partecipante]) -> [StatoDestinatario] {
        EsclusioniService.stati(di: donatore, tra: membri, esclusioni: esclusioni)
    }

    /// I membri che `donatore` ha escluso, nell'ordine dei membri del gruppo.
    func escluse(da donatore: Partecipante, tra membri: [Partecipante]) -> [Partecipante] {
        membri.filter { esclusioni.contains(Coppia(donatore: donatore.id, ricevente: $0.id)) }
    }

    /// Esclude i membri che erano già stati abbinati a `donatore` nelle estrazioni passate.
    func escludiGiaAbbinati(_ riceventi: Set<UUID>, donatore: Partecipante,
                            in gruppo: GruppoOnline) async {
        for ricevente in gruppo.membri where riceventi.contains(ricevente.id) {
            let coppia = Coppia(donatore: donatore.id, ricevente: ricevente.id)
            guard ricevente.id != donatore.id, !esclusioni.contains(coppia) else { continue }
            await cambia(donatore: donatore, ricevente: ricevente, ammessa: false, in: gruppo)
        }
    }

    /// Esclude o riammette una coppia: aggiorna subito la lista e poi la salva, tornando
    /// com'era se il salvataggio fallisce.
    func cambia(donatore: Partecipante, ricevente: Partecipante, ammessa: Bool,
                in gruppo: GruppoOnline) async {
        let coppia = Coppia(donatore: donatore.id, ricevente: ricevente.id)
        var nuove = esclusioni
        switch EsclusioniService.imposta(coppia, ammessa: ammessa, tra: gruppo.membri,
                                         esclusioni: &nuove) {
        case .bloccato:
            return
        case .ultimoDestinatario:
            center.showToast(String(localized: "escludi_unico_destinatario"))
            return
        case .applicato:
            break
        }
        let precedenti = esclusioni
        esclusioni = nuove
        do {
            if ammessa {
                try await repository.rimuovi(coppia, gruppo: gruppo.id)
            } else {
                try await repository.aggiungi(coppia, gruppo: gruppo.id)
            }
        } catch {
            log.error("Salvataggio esclusione fallito: \(String(describing: error))")
            esclusioni = precedenti
            center.showToast(String(localized: "esclusioni_errore"))
        }
    }
}
