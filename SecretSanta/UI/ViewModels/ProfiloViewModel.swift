import Foundation
import Observation
import OSLog

/// Il profilo dell'utente loggato e il suo salvataggio.
@Observable
final class ProfiloViewModel {
    private(set) var profilo: Partecipante?
    private(set) var salvataggioInCorso = false
    /// Il primo caricamento è finito (anche con errore): serve a non mostrare la home per un
    /// istante prima del modulo del primo accesso.
    private(set) var caricamentoTerminato = false

    private let repository: ProfiloRepository
    private let center: GestoreOverlay
    private let log = Logger(subsystem: "com.roo.secretsanta", category: "profilo")

    init(repository: ProfiloRepository, center: GestoreOverlay) {
        self.repository = repository
        self.center = center
    }

    /// Mancano dati che servono agli altri membri per riconoscerti. Resta false finché il profilo
    /// non è stato caricato, così un errore di rete non blocca l'app dietro il modulo.
    var daCompletare: Bool {
        guard let profilo else { return false }
        return profilo.nome.isEmpty || profilo.cognome.isEmpty
            || profilo.avatar == AvatarService.nonAssegnato
    }

    func carica() async {
        defer { caricamentoTerminato = true }
        do {
            profilo = try await repository.mio()
        } catch {
            log.error("Caricamento profilo fallito: \(String(describing: error))")
        }
    }

    /// Chiamato al logout, così il prossimo utente non vede il profilo del precedente.
    func svuota() {
        profilo = nil
        caricamentoTerminato = false
    }

    /// Restituisce true se il profilo è stato salvato.
    func salva(nome: String, cognome: String, telefono: String, avatar: String) async -> Bool {
        guard var aggiornato = profilo, !salvataggioInCorso else { return false }
        aggiornato.nome = nome.trimmingCharacters(in: .whitespacesAndNewlines)
        aggiornato.cognome = cognome.trimmingCharacters(in: .whitespacesAndNewlines)
        aggiornato.telefono = telefono
        aggiornato.avatar = avatar
        salvataggioInCorso = true
        defer { salvataggioInCorso = false }
        do {
            try await repository.aggiorna(aggiornato)
            profilo = aggiornato
            return true
        } catch {
            log.error("Salvataggio profilo fallito: \(String(describing: error))")
            center.showToast(String(localized: "profilo_errore"))
            return false
        }
    }
}
