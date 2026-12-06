import Foundation
import Observation
import OSLog

/// I gruppi online dell'utente loggato: elenco, creazione e ingresso con codice invito.
@Observable
final class GruppiOnlineViewModel {
    private(set) var gruppi: [GruppoOnline] = []
    private(set) var inCaricamento = false

    private let repository: GruppiOnlineRepository
    private let center: GestoreOverlay
    private let log = Logger(subsystem: "com.roo.secretsanta", category: "gruppi")

    init(repository: GruppiOnlineRepository, center: GestoreOverlay) {
        self.repository = repository
        self.center = center
    }

    func gruppo(_ id: UUID) -> GruppoOnline? {
        gruppi.first { $0.id == id }
    }

    func carica() async {
        inCaricamento = true
        defer { inCaricamento = false }
        do {
            gruppi = try await repository.mieiGruppi()
        } catch {
            log.error("Caricamento gruppi fallito: \(String(describing: error))")
            center.showToast(String(localized: "gruppi_errore"))
        }
    }

    /// Chiamato al logout, così il prossimo utente non vede i gruppi del precedente.
    func svuota() {
        gruppi = []
    }

    /// Restituisce il gruppo creato, o nil se la creazione è fallita.
    func crea(nome: String) async -> GruppoOnline? {
        let nome = nome.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nome.isEmpty else { return nil }
        do {
            let nuovo = try await repository.creaGruppo(nome: nome)
            inserisci(nuovo)
            return nuovo
        } catch {
            log.error("Creazione gruppo fallita: \(String(describing: error))")
            center.showToast(String(localized: "gruppi_errore"))
            return nil
        }
    }

    /// Restituisce il gruppo in cui si è entrati, o nil se il codice non è valido o c'è un errore.
    func entra(codice: String) async -> GruppoOnline? {
        let codice = codice.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !codice.isEmpty else { return nil }
        do {
            let gruppo = try await repository.entra(codice: codice)
            inserisci(gruppo)
            return gruppo
        } catch ErroreGruppi.codiceNonValido {
            center.showToast(String(localized: "codice_non_valido"))
            return nil
        } catch {
            log.error("Ingresso nel gruppo fallito: \(String(describing: error))")
            center.showToast(String(localized: "gruppi_errore"))
            return nil
        }
    }

    /// Il creatore cambia il nome del gruppo. Restituisce true se il nome è stato salvato.
    func rinomina(_ gruppo: GruppoOnline, in nome: String) async -> Bool {
        let nome = nome.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nome.isEmpty, nome != gruppo.nome else { return false }
        do {
            try await repository.rinomina(gruppo: gruppo.id, nome: nome)
        } catch {
            log.error("Rinomina gruppo fallita: \(String(describing: error))")
            center.showToast(String(localized: "gruppi_errore"))
            return false
        }
        if let i = gruppi.firstIndex(where: { $0.id == gruppo.id }) {
            gruppi[i].nome = nome
        }
        return true
    }

    /// Il creatore toglie un membro dal gruppo. Restituisce true se è stato rimosso.
    func rimuoviMembro(_ membro: Partecipante, da gruppo: GruppoOnline) async -> Bool {
        do {
            try await repository.rimuoviMembro(membro.id, da: gruppo.id)
        } catch {
            log.error("Rimozione membro fallita: \(String(describing: error))")
            center.showToast(String(localized: "gruppi_errore"))
            return false
        }
        if let i = gruppi.firstIndex(where: { $0.id == gruppo.id }) {
            gruppi[i].membri.removeAll { $0.id == membro.id }
        }
        center.showToast(String(localized: "membro_rimosso"))
        return true
    }

    /// Il creatore elimina il gruppo con tutto ciò che contiene. Restituisce true se eliminato.
    func elimina(_ gruppo: GruppoOnline) async -> Bool {
        do {
            try await repository.elimina(gruppo: gruppo.id)
        } catch {
            log.error("Eliminazione gruppo fallita: \(String(describing: error))")
            center.showToast(String(localized: "gruppi_errore"))
            return false
        }
        gruppi.removeAll { $0.id == gruppo.id }
        center.showToast(String(localized: "gruppo_eliminato"))
        return true
    }

    private func inserisci(_ gruppo: GruppoOnline) {
        gruppi.removeAll { $0.id == gruppo.id }
        gruppi.insert(gruppo, at: 0)
    }
}
