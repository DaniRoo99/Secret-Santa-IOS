import Foundation
import Observation

/// Logica delle schermate "Partecipanti" ed "Esclusioni": aggiunta, modifica, eliminazione,
/// esclusioni e passaggio alla schermata successiva.
@Observable
final class PartecipantiViewModel {
    private let sessione: SessioneViewModel
    private let navigazione: Navigazione
    private let center: GestoreOverlay

    init(sessione: SessioneViewModel, navigazione: Navigazione, center: GestoreOverlay) {
        self.sessione = sessione
        self.navigazione = navigazione
        self.center = center
    }

    var partecipanti: [Partecipante] { sessione.partecipanti }
    var elencoPieno: Bool { sessione.partecipanti.count == Configurazione.numMaxPartecipanti }
    var haEsclusioni: Bool { !sessione.esclusioni.isEmpty }
    var puoAndareAvanti: Bool { sessione.partecipanti.count > 1 }
    var haStorico: Bool { sessione.haStorico }

    // MARK: Partecipanti

    func apriInserimento() {
        center.showDialog(.inserimento(nil) { [self] nuovo in aggiungi(nuovo) })
    }

    func modifica(_ partecipante: Partecipante) {
        center.showDialog(.inserimento(partecipante) { [self] aggiornato in applica(aggiornato) })
    }

    func elimina(_ partecipante: Partecipante) {
        guard let index = sessione.partecipanti.firstIndex(where: { $0.id == partecipante.id }) else { return }
        let eliminato = sessione.partecipanti[index]
        let esclusioniPrima = sessione.esclusioni
        sessione.partecipanti.remove(at: index)
        sessione.esclusioni = EsclusioniService.ripulisci(sessione.esclusioni, tra: sessione.partecipanti)
        let sessione = sessione
        center.timerSnackbar(
            contentText: "partecipante_eliminato",
            buttonLabel: "annulla",
            second: 5,
            afterTimeExecute: {
                sessione.listaAvatar.append(eliminato.avatar)
            },
            ifUndoExecute: {
                sessione.partecipanti.insert(eliminato, at: min(index, sessione.partecipanti.count))
                // ripristina anche le esclusioni che coinvolgevano il partecipante eliminato
                sessione.esclusioni = EsclusioniService.ripulisci(
                    sessione.esclusioni.union(esclusioniPrima), tra: sessione.partecipanti)
            }
        )
    }

    private func aggiungi(_ nuovo: Partecipante) {
        guard !sessione.partecipanti.contains(where: { $0.sembraLaStessaPersona(di: nuovo) }) else {
            center.showFlushbar(title: "attenzione", message: "partecipante_presente")
            return
        }
        // prima assegno l'avatar al partecipante e poi lo aggiungo alla lista
        guard let avatar = AvatarService.assegnaAvatarRandom(&sessione.listaAvatar) else { return }
        var partecipante = nuovo
        partecipante.avatar = avatar
        sessione.partecipanti.append(partecipante)
    }

    /// Applica la modifica solo se qualcosa è cambiato e non crea un duplicato di un altro partecipante.
    private func applica(_ aggiornato: Partecipante) {
        guard let index = sessione.partecipanti.firstIndex(where: { $0.id == aggiornato.id }),
              sessione.partecipanti[index] != aggiornato else { return }
        let duplicato = sessione.partecipanti.contains {
            $0.id != aggiornato.id && $0.sembraLaStessaPersona(di: aggiornato)
        }
        if duplicato {
            center.showFlushbar(title: "attenzione", message: "partecipante_presente")
            return
        }
        sessione.partecipanti[index] = aggiornato
    }

    // MARK: Esclusioni

    func apriEsclusioni(di partecipante: Partecipante) {
        center.showDialog(.escludi(partecipante))
    }

    func eliminaTutteLeEsclusioni() {
        sessione.esclusioni = []
    }

    /// Per ogni altro partecipante, se `donatore` può regalargli, se l'ha escluso o se è bloccato.
    func statiDestinatari(di donatore: Partecipante) -> [StatoDestinatario] {
        EsclusioniService.stati(di: donatore, tra: sessione.partecipanti, esclusioni: sessione.esclusioni)
    }

    /// Esclude o riammette un destinatario; se non è ammesso (es. ultimo rimasto) avvisa l'utente.
    func cambiaEsclusione(donatore: Partecipante, ricevente: Partecipante, ammessa: Bool) {
        let coppia = Coppia(donatore: donatore.id, ricevente: ricevente.id)
        let esito = EsclusioniService.imposta(coppia, ammessa: ammessa, tra: sessione.partecipanti,
                                              esclusioni: &sessione.esclusioni)
        if esito == .ultimoDestinatario {
            center.showFlushbar(title: "attenzione", message: "escludi_unico_destinatario")
        }
    }

    // MARK: Avanti

    /// Fase 1 → esclusioni; fase 2 → estrazione e invio mail.
    func avanti(fase: Int) {
        sessione.salvaGruppo()
        if fase == 1 {
            navigazione.path.append(.esclusioni)
        } else if let accoppiamenti = AbbinamentiService.creaAccoppiamenti(
                    sessione.partecipanti,
                    esclusioni: sessione.esclusioni,
                    penalita: sessione.penalita(),
                    politica: sessione.politicaRipetizioni) {
            sessione.accoppiamenti = accoppiamenti
            navigazione.path.append(.invia)
        } else {
            center.showFlushbar(title: "attenzione", message: "abbinamento_impossibile")
        }
    }
}
