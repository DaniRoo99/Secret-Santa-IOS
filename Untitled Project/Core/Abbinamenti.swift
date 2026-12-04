import Foundation

// MARK: - Inserimento partecipanti

/// Ricostruisce i destinatari ammessi di ogni partecipante. Se `mantieniEsclusioni` è true le
/// esclusioni scelte dall'utente vengono riapplicate (es. dopo aver aggiunto o modificato qualcuno).
func aggiornaDestinatariAmmessi(_ partecipanti: [Partecipante], mantieniEsclusioni: Bool = true) {
    let esclusioni = mantieniEsclusioni ? esclusioniUtente(partecipanti) : []
    for partecipante in partecipanti {
        var list = Destinatario.createListDestinatariFromPartecipanti(partecipanti)
        list.removeAll { $0.destinatario == partecipante }
        partecipante.destinatariAmmessi = list
        partecipante.ultimoDestinatarioDisponibile = nil
    }
    applicaEsclusioni(esclusioni, a: partecipanti)
}

/// Esclusioni scelte dall'utente (non quelle bloccate automaticamente).
func esclusioniUtente(_ partecipanti: [Partecipante]) -> [Coppia] {
    partecipanti.flatMap { p in
        p.destinatariAmmessi
            .filter { !$0.enabled && !$0.blocked }
            .map { Coppia(donatore: p.id, ricevente: $0.destinatario.id) }
    }
}

/// Riapplica delle esclusioni salvate. Quelle non più valide (partecipante assente o ultimo
/// destinatario rimasto) vengono ignorate.
func applicaEsclusioni(_ esclusioni: [Coppia], a partecipanti: [Partecipante]) {
    for coppia in esclusioni {
        guard let p = partecipanti.first(where: { $0.id == coppia.donatore }),
              let dest = p.destinatariAmmessi.first(where: { $0.destinatario.id == coppia.ricevente }),
              dest.enabled else { continue }
        cambiaStatoDestinatario(dest, di: p, false, lista: partecipanti)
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

/// Quanto evitare di ripetere gli abbinamenti degli anni passati.
nonisolated enum EvitaRipetizioni: String, Codable, CaseIterable, Identifiable, Sendable {
    case no, preferibilmente, forte
    var id: String { rawValue }

    /// Peso della penalità storica rispetto al rumore casuale (in [0, 1)).
    var peso: Double {
        switch self {
        case .no: 0
        case .preferibilmente: 0.5
        case .forte: 1_000
        }
    }
}

/// Penalità di ogni coppia donatore → destinatario in base allo storico: ogni estrazione passata
/// in cui la coppia è comparsa aggiunge 0.5^(anniFa - 1), dove le estrazioni sono contate dalla più
/// recente (1 = l'ultima). Ripetizioni recenti e frequenti pesano di più, quelle vecchie sfumano.
func penalitaStorico(_ estrazioni: [Estrazione]) -> [Coppia: Double] {
    var penalita: [Coppia: Double] = [:]
    for (indice, estrazione) in estrazioni.sorted(by: { $0.data > $1.data }).enumerated() {
        let peso = pow(0.5, Double(indice))
        for coppia in estrazione.coppie {
            penalita[coppia, default: 0] += peso
        }
    }
    return penalita
}

/// Crea gli abbinamenti: ogni partecipante regala a uno dei suoi destinatari abilitati e ogni
/// destinatario riceve un solo regalo. Le esclusioni sono vincoli rigidi; lo storico aggiunge solo
/// un costo, quindi non rende mai impossibile un'estrazione.
///
/// È un problema di assegnamento a costo minimo (algoritmo ungherese, O(n³)): costo di una coppia =
/// penalità storica × peso + rumore casuale in [0, 1). Con peso `.forte` una ripetizione viene evitata
/// ogni volta che esiste un'alternativa; con `.preferibilmente` è sfavorita ma non vietata, così nei
/// gruppi molto piccoli l'estrazione non diventa prevedibile; con `.no` l'estrazione è casuale.
///
/// Restituisce copie dei partecipanti con `destinatario` valorizzato, oppure nil se nessun abbinamento
/// rispetta le esclusioni.
func creaAccoppiamenti(_ partecipanti: [Partecipante],
                       penalita: [Coppia: Double] = [:],
                       evita: EvitaRipetizioni = .forte,
                       random: () -> Double = { Double.random(in: 0..<1) }) -> [Partecipante]? {
    let n = partecipanti.count
    guard n > 1 else { return nil }
    let indice = Dictionary(uniqueKeysWithValues: partecipanti.enumerated().map { ($1.id, $0) })

    // Costo ammesso: costo[i][j] per donatore i → destinatario j, nil se vietato.
    var costo = [[Double?]](repeating: [Double?](repeating: nil, count: n), count: n)
    for (i, p) in partecipanti.enumerated() {
        for dest in p.destinatariAmmessi where dest.enabled {
            guard let j = indice[dest.destinatario.id], j != i else { continue }
            let storico = penalita[Coppia(donatore: p.id, ricevente: dest.destinatario.id)] ?? 0
            costo[i][j] = storico * evita.peso + random()
        }
    }

    guard let assegnamento = assegnamentoCostoMinimo(costo) else { return nil }
    return partecipanti.indices.map { i in
        let copia = partecipanti[i].copy()
        copia.destinatario = partecipanti[assegnamento[i]]
        return copia
    }
}

/// Algoritmo ungherese (versione con potenziali, O(n³)) su una matrice quadrata.
/// Le celle nil sono vietate. Restituisce per ogni riga la colonna assegnata, oppure nil se non
/// esiste un assegnamento completo che usi solo celle ammesse.
func assegnamentoCostoMinimo(_ costo: [[Double?]]) -> [Int]? {
    let n = costo.count
    guard n > 0 else { return [] }
    let massimo = costo.joined().compactMap { $0 }.max() ?? 0
    // Costo "proibito": più grande di qualunque assegnamento composto solo da celle ammesse.
    let proibito = (massimo + 1) * Double(n + 1)

    // Indici 1-based come nella formulazione classica; riga/colonna 0 sono fittizie.
    var u = [Double](repeating: 0, count: n + 1)
    var v = [Double](repeating: 0, count: n + 1)
    var p = [Int](repeating: 0, count: n + 1)   // p[j] = riga assegnata alla colonna j
    var way = [Int](repeating: 0, count: n + 1)

    for i in 1...n {
        p[0] = i
        var j0 = 0
        var minv = [Double](repeating: .infinity, count: n + 1)
        var used = [Bool](repeating: false, count: n + 1)
        repeat {
            used[j0] = true
            let i0 = p[j0]
            var delta = Double.infinity
            var j1 = 0
            for j in 1...n where !used[j] {
                let c = costo[i0 - 1][j - 1] ?? proibito
                let cur = c - u[i0] - v[j]
                if cur < minv[j] {
                    minv[j] = cur
                    way[j] = j0
                }
                if minv[j] < delta {
                    delta = minv[j]
                    j1 = j
                }
            }
            for j in 0...n {
                if used[j] {
                    u[p[j]] += delta
                    v[j] -= delta
                } else {
                    minv[j] -= delta
                }
            }
            j0 = j1
        } while p[j0] != 0
        repeat {
            let j1 = way[j0]
            p[j0] = p[j1]
            j0 = j1
        } while j0 != 0
    }

    var risultato = [Int](repeating: 0, count: n)
    for j in 1...n {
        let i = p[j] - 1
        guard costo[i][j - 1] != nil else { return nil }
        risultato[i] = j - 1
    }
    return risultato
}

// MARK: - Esclusioni

/// Logica dello switch di esclusione. Restituisce false se l'operazione non è ammessa
/// (destinatario bloccato, oppure si sta escludendo l'ultimo destinatario rimasto).
@discardableResult
func cambiaStatoDestinatario(_ dest: Destinatario, di partecipante: Partecipante, _ value: Bool,
                             lista: [Partecipante]) -> Bool {
    guard !dest.blocked else { return false }
    dest.enabled = value
    if partecipante.destinatariAmmessi.filter({ $0.enabled }).isEmpty {
        dest.enabled = true
        return false
    }
    if checkIfOnlyOneDestinatarioEnabled(partecipante.destinatariAmmessi) {
        if let d = partecipante.destinatariAmmessi.first(where: { $0.enabled }) {
            bloccaDestinatarioAgliAltriPartecipantiTranneCheAlMio(lista, partecipante, d, true)
            partecipante.ultimoDestinatarioDisponibile = d
        }
    } else if let ultimo = partecipante.ultimoDestinatarioDisponibile {
        unlockDestinatario(lista, ultimo)
        partecipante.ultimoDestinatarioDisponibile = nil
    }
    return true
}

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
