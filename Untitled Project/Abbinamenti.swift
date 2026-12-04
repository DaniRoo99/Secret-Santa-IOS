import Foundation

// MARK: - Inserimento partecipanti

func aggiornaDestinatariAmmessi(_ partecipanti: [Partecipante]) {
    for partecipante in partecipanti {
        var list = Destinatario.createListDestinatariFromPartecipanti(partecipanti)
        list.removeAll { $0.destinatario == partecipante }
        partecipante.destinatariAmmessi = list
    }
}

func areThereEsclusioni(_ partecipanti: [Partecipante]) -> Bool {
    partecipanti.contains { p in p.destinatariAmmessi.contains { !$0.enabled } }
}

/// Assegna un avatar casuale (rimuovendolo dalla lista di quelli disponibili).
func assegnaAvatarRandom(_ listaAvatar: inout [String]) -> String? {
    guard !listaAvatar.isEmpty else { return nil }
    let avatarNum = listaAvatar.count == 1 ? 0 : Int.random(in: 0..<(listaAvatar.count - 1))
    return listaAvatar.remove(at: avatarNum)
}

// MARK: - Abbinamenti

/// Crea gli abbinamenti lavorando su una copia della lista. Restituisce nil se un partecipante
/// non ha più destinatari disponibili.
func creaAccoppiamenti(_ partecipanti: [Partecipante]) -> [Partecipante]? {
    var result: [Partecipante] = []
    let list = partecipanti.map { $0.copy() }
    for partecipante in list {
        let destinatari = partecipante.destinatariAmmessi.filter { $0.enabled }
        guard let d = destinatari.randomElement() else { return nil }
        partecipante.destinatario = d.destinatario
        result.append(partecipante)

        // tolgo il destinatario selezionato dagli altri partecipanti
        rimuoviDestinatarioRicorsivo(list, partecipante, d, true)
    }
    return result
}

func rimuoviDestinatarioRicorsivo(_ partecipanti: [Partecipante], _ p: Partecipante, _ d: Destinatario, _ fromOutside: Bool) {
    for element in partecipanti where element != p {
        for dest in element.destinatariAmmessi {
            if dest == d { dest.enabled = false }
            // se rimane con un solo destinatario lo blocco a tutti gli altri
            let dList = element.destinatariAmmessi.filter { $0.enabled }
            if fromOutside && dList.count == 1 {
                rimuoviDestinatarioRicorsivo(partecipanti, element, dList[0], false)
            }
        }
    }
}

// MARK: - Esclusioni

func checkIfOnlyOneDestinatarioEnabled(_ destinatari: [Destinatario]) -> Bool {
    destinatari.filter { $0.enabled }.count == 1
}

func unlockDestinatario(_ list: [Partecipante], _ destinatario: Destinatario) {
    for element in list {
        if let index = element.destinatariAmmessi.firstIndex(of: destinatario),
           element.destinatariAmmessi[index].blocked {
            element.destinatariAmmessi[index].blocked = false
            element.destinatariAmmessi[index].enabled = true
        }
    }
}

func bloccaDestinatarioAgliAltriPartecipantiTranneCheAlMio(_ list: [Partecipante], _ part: Partecipante,
                                                           _ dest: Destinatario, _ fromOutside: Bool) {
    for partecipante in list where part != partecipante {
        if let index = partecipante.destinatariAmmessi.firstIndex(of: dest) {
            partecipante.destinatariAmmessi[index].enabled = false
            partecipante.destinatariAmmessi[index].blocked = true
            let dList = partecipante.destinatariAmmessi.filter { $0.enabled }
            if fromOutside && dList.count == 1 {
                bloccaDestinatarioAgliAltriPartecipantiTranneCheAlMio(list, partecipante, dList[0], false)
            }
        }
    }
}
