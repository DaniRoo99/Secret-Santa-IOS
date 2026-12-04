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
    guard let index = listaAvatar.indices.randomElement() else { return nil }
    return listaAvatar.remove(at: index)
}

// MARK: - Abbinamenti

/// Crea gli abbinamenti: ogni partecipante regala a uno dei suoi destinatari abilitati e ogni
/// destinatario riceve un solo regalo. Il problema è un matching bipartito, risolto con l'algoritmo
/// dei cammini aumentanti (Kuhn): se un abbinamento valido esiste viene sempre trovato.
/// Gli ordini vengono mescolati per ottenere un'estrazione casuale.
/// Restituisce copie dei partecipanti con `destinatario` valorizzato, oppure nil se non esiste
/// alcun abbinamento compatibile con le esclusioni.
func creaAccoppiamenti(_ partecipanti: [Partecipante]) -> [Partecipante]? {
    guard partecipanti.count > 1 else { return nil }
    let presenti = Set(partecipanti.map { ObjectIdentifier($0) })
    let candidati: [[Partecipante]] = partecipanti.map { p in
        p.destinatariAmmessi
            .filter { $0.enabled && $0.destinatario !== p && presenti.contains(ObjectIdentifier($0.destinatario)) }
            .map(\.destinatario)
            .shuffled()
    }

    // destinatario -> indice del partecipante che gli fa il regalo
    var donatoreDi: [ObjectIdentifier: Int] = [:]

    func cercaCammino(_ i: Int, _ visitati: inout Set<ObjectIdentifier>) -> Bool {
        for d in candidati[i] {
            let key = ObjectIdentifier(d)
            guard visitati.insert(key).inserted else { continue }
            if let altro = donatoreDi[key], !cercaCammino(altro, &visitati) { continue }
            donatoreDi[key] = i
            return true
        }
        return false
    }

    for i in partecipanti.indices.shuffled() {
        var visitati = Set<ObjectIdentifier>()
        guard cercaCammino(i, &visitati) else { return nil }
    }

    var scelti = [Partecipante?](repeating: nil, count: partecipanti.count)
    for (key, i) in donatoreDi {
        scelti[i] = partecipanti.first { ObjectIdentifier($0) == key }
    }
    return partecipanti.indices.map { i in
        let copia = partecipanti[i].copy()
        copia.destinatario = scelti[i]
        return copia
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
