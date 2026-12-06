import Foundation

/// Regole sulle esclusioni: quali coppie donatore → ricevente non sono ammesse.
///
/// Le esclusioni scelte dall'utente sono un insieme di `Coppia`. Da sole non dicono tutto: se a un
/// donatore resta un solo destinatario possibile, nessun altro può più regalare a quella persona, e
/// questo può propagarsi ad altri donatori. Queste coppie "bloccate" non si salvano: si ricavano ogni
/// volta da partecipanti ed esclusioni, così non possono mai restare incoerenti.
enum EsclusioniService {
    /// Coppie che nessuno può scegliere perché il ricevente è l'unico rimasto a un altro donatore.
    /// La propagazione si ripete finché compaiono nuovi blocchi.
    static func bloccate(tra partecipanti: [Partecipante], esclusioni: Set<Coppia>) -> Set<Coppia> {
        var bloccate = Set<Coppia>()
        var cambiato = true
        while cambiato {
            cambiato = false
            for donatore in partecipanti {
                let ammessi = partecipanti.filter { ricevente in
                    let coppia = Coppia(donatore: donatore.id, ricevente: ricevente.id)
                    return ricevente.id != donatore.id
                        && !esclusioni.contains(coppia)
                        && !bloccate.contains(coppia)
                }
                guard ammessi.count == 1, let unico = ammessi.first else { continue }
                for altro in partecipanti where altro.id != donatore.id && altro.id != unico.id {
                    let coppia = Coppia(donatore: altro.id, ricevente: unico.id)
                    if bloccate.insert(coppia).inserted { cambiato = true }
                }
            }
        }
        return bloccate
    }

    /// Per ogni altro partecipante, se `donatore` può regalargli, se l'utente lo ha escluso o se è
    /// bloccato. L'ordine è quello della lista dei partecipanti.
    static func stati(di donatore: Partecipante, tra partecipanti: [Partecipante],
                      esclusioni: Set<Coppia>) -> [StatoDestinatario] {
        let bloccate = bloccate(tra: partecipanti, esclusioni: esclusioni)
        return partecipanti.filter { $0.id != donatore.id }.map { ricevente in
            let coppia = Coppia(donatore: donatore.id, ricevente: ricevente.id)
            // Una coppia scelta dall'utente resta modificabile anche se sarebbe bloccata comunque.
            let stato: StatoEsclusione = esclusioni.contains(coppia) ? .escluso
                : bloccate.contains(coppia) ? .bloccato : .ammesso
            return StatoDestinatario(ricevente: ricevente, stato: stato)
        }
    }

    /// Esclude (`ammessa: false`) o riammette (`ammessa: true`) una coppia. Non si può modificare una
    /// coppia bloccata, né escludere l'ultimo destinatario rimasto a un donatore: in quei casi le
    /// esclusioni restano invariate.
    ///
    /// Una coppia che l'utente aveva escluso e che risulta anche bloccata si può comunque riammettere:
    /// da quel momento sarà solo bloccata.
    static func imposta(_ coppia: Coppia, ammessa: Bool, tra partecipanti: [Partecipante],
                        esclusioni: inout Set<Coppia>) -> EsitoEsclusione {
        let soloBloccata = !esclusioni.contains(coppia)
            && bloccate(tra: partecipanti, esclusioni: esclusioni).contains(coppia)
        guard !soloBloccata else { return .bloccato }
        var nuove = esclusioni
        if ammessa { nuove.remove(coppia) } else { nuove.insert(coppia) }
        let bloccateDopo = bloccate(tra: partecipanti, esclusioni: nuove)
        let resta = partecipanti.contains { ricevente in
            let candidata = Coppia(donatore: coppia.donatore, ricevente: ricevente.id)
            return ricevente.id != coppia.donatore
                && !nuove.contains(candidata)
                && !bloccateDopo.contains(candidata)
        }
        guard resta else { return .ultimoDestinatario }
        esclusioni = nuove
        return .applicato
    }

    /// Toglie le esclusioni che non hanno più senso: quelle con partecipanti non più presenti e quelle
    /// di un donatore che finirebbe per escludere tutti gli altri.
    static func ripulisci(_ esclusioni: Set<Coppia>, tra partecipanti: [Partecipante]) -> Set<Coppia> {
        let presenti = Set(partecipanti.map(\.id))
        var valide = esclusioni.filter {
            presenti.contains($0.donatore) && presenti.contains($0.ricevente) && $0.donatore != $0.ricevente
        }
        for donatore in partecipanti {
            let sue = valide.filter { $0.donatore == donatore.id }
            if sue.count >= partecipanti.count - 1 { valide.subtract(sue) }
        }
        return valide
    }
}
