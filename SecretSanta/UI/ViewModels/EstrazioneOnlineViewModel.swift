import Foundation
import Observation
import OSLog

/// L'estrazione di un gruppo online: il creatore la calcola sul proprio dispositivo senza
/// mostrarla, la salva su Supabase e poi spedisce a ognuno la mail con il suo abbinato.
/// Ogni utente legge dal database solo il proprio abbinamento.
@Observable
final class EstrazioneOnlineViewModel {
    /// Estrazione appena salvata, tenuta in memoria finché tutte le mail non sono partite: serve a
    /// rimandare solo quelle mancanti senza rifare l'estrazione. Si perde chiudendo l'app, ma gli
    /// abbinamenti restano comunque leggibili da ognuno nell'app.
    struct InSospeso {
        let gruppo: UUID
        let coppie: [Coppia]
        var inviate: Set<UUID> = []
    }

    /// Gli abbinamenti dell'utente loggato nel gruppo aperto, dal più recente.
    private(set) var miei: [MioAbbinamento] = []
    private(set) var inCorso = false
    private(set) var inSospeso: InSospeso?

    private let repository: EstrazioniOnlineRepository
    private let invioMail: InvioMailService
    private let center: GestoreOverlay
    private let log = Logger(subsystem: "com.roo.secretsanta", category: "estrazione")
    private var gruppoCorrente: UUID?

    /// Servono almeno tre membri: con due, ognuno regalerebbe all'altro.
    static let membriMinimi = 3

    init(repository: EstrazioniOnlineRepository, invioMail: InvioMailService, center: GestoreOverlay) {
        self.repository = repository
        self.invioMail = invioMail
        self.center = center
    }

    var ultimo: MioAbbinamento? { miei.first }

    /// Chi è stato abbinato all'utente nelle estrazioni passate: serve a precompilare le esclusioni.
    var riceventiPassati: Set<UUID> { Set(miei.map(\.ricevente)) }

    func carica(gruppo: UUID) async {
        if gruppoCorrente != gruppo { miei = [] }
        gruppoCorrente = gruppo
        do {
            miei = try await repository.mieiAbbinamenti(gruppo: gruppo)
        } catch {
            log.error("Caricamento abbinamenti fallito: \(String(describing: error))")
        }
    }

    /// Chiamato al logout, così il prossimo utente non vede gli abbinamenti del precedente.
    func svuota() {
        miei = []
        inSospeso = nil
        gruppoCorrente = nil
    }

    /// Calcola l'estrazione con le esclusioni di tutti, la salva e spedisce le mail.
    /// Le coppie non vengono mai mostrate al creatore.
    func estrai(in gruppo: GruppoOnline, esclusioni: Set<Coppia>) async {
        guard !inCorso, gruppo.membri.count >= Self.membriMinimi else { return }
        inCorso = true
        center.isLoading = true
        defer {
            inCorso = false
            center.isLoading = false
        }

        // Lo storico è nelle esclusioni di ognuno (ciascuno vede i propri abbinamenti passati),
        // quindi qui non servono penalità: contano solo le esclusioni, che sono vincoli rigidi.
        guard let coppie = AbbinamentiService.creaAccoppiamenti(
            gruppo.membri, esclusioni: esclusioni, penalita: [:], politica: .no) else {
            center.showFlushbar(title: "attenzione", message: "abbinamento_impossibile")
            return
        }
        do {
            try await repository.salva(coppie, gruppo: gruppo.id)
        } catch {
            log.error("Salvataggio estrazione fallito: \(String(describing: error))")
            center.showFlushbar(title: "errore_titolo", message: "estrazione_errore")
            return
        }
        inSospeso = InSospeso(gruppo: gruppo.id, coppie: coppie)
        await carica(gruppo: gruppo.id)
        await inviaMail(in: gruppo)
    }

    /// Rimanda le mail che non erano partite dopo l'ultima estrazione.
    func rimandaMail(in gruppo: GruppoOnline) async {
        guard !inCorso, inSospeso?.gruppo == gruppo.id else { return }
        inCorso = true
        center.isLoading = true
        defer {
            inCorso = false
            center.isLoading = false
        }
        await inviaMail(in: gruppo)
    }

    private func inviaMail(in gruppo: GruppoOnline) async {
        guard let sospeso = inSospeso, sospeso.gruppo == gruppo.id else { return }
        let tutteInviate = await invioMail.invia(
            sospeso.coppie, tra: gruppo.membri, giaInviate: sospeso.inviate) { [self] donatore in
                inSospeso?.inviate.insert(donatore)
            }
        if tutteInviate {
            inSospeso = nil
            center.showToast(String(localized: "mail_inviate"))
        } else {
            center.showFlushbar(title: "errore_titolo", message: "errore_invio_mail")
        }
    }
}
