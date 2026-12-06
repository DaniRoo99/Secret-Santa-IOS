import Foundation

/// Sorteggio dei Secret Santa: assegnamento a costo minimo e penalità dello storico.
enum AbbinamentiService {
    /// Crea gli abbinamenti: ogni partecipante regala a una persona che non ha escluso e ogni
    /// destinatario riceve un solo regalo. Le esclusioni sono vincoli rigidi; lo storico aggiunge solo
    /// un costo, quindi non rende mai impossibile un'estrazione.
    ///
    /// È un problema di assegnamento a costo minimo (algoritmo ungherese, O(n³)): costo di una coppia =
    /// penalità storica × peso + rumore casuale in [0, 1). Con peso `.forte` una ripetizione viene evitata
    /// ogni volta che esiste un'alternativa; con `.preferibilmente` è sfavorita ma non vietata, così nei
    /// gruppi molto piccoli l'estrazione non diventa prevedibile; con `.no` l'estrazione è casuale.
    ///
    /// Restituisce una coppia donatore → ricevente per ogni partecipante, nell'ordine della lista, oppure
    /// nil se nessun abbinamento rispetta le esclusioni.
    static func creaAccoppiamenti(_ partecipanti: [Partecipante],
                                  esclusioni: Set<Coppia> = [],
                                  penalita: [Coppia: Double] = [:],
                                  politica: PoliticaRipetizioni = .forte,
                                  random: () -> Double = { Double.random(in: 0..<1) }) -> [Coppia]? {
        let n = partecipanti.count
        guard n > 1 else { return nil }

        // Costo ammesso: costo[i][j] per donatore i → destinatario j, nil se vietato.
        var costo = [[Double?]](repeating: [Double?](repeating: nil, count: n), count: n)
        for i in 0..<n {
            for j in 0..<n where j != i {
                let coppia = Coppia(donatore: partecipanti[i].id, ricevente: partecipanti[j].id)
                if esclusioni.contains(coppia) { continue }
                costo[i][j] = (penalita[coppia] ?? 0) * peso(di: politica) + random()
            }
        }

        guard let assegnamento = assegnamentoCostoMinimo(costo) else { return nil }
        return partecipanti.indices.map { i in
            Coppia(donatore: partecipanti[i].id, ricevente: partecipanti[assegnamento[i]].id)
        }
    }

    /// Peso della penalità storica rispetto al rumore casuale (in [0, 1)): con `.forte` una
    /// ripetizione costa più di qualunque alternativa, con `.no` lo storico viene ignorato.
    private static func peso(di politica: PoliticaRipetizioni) -> Double {
        switch politica {
        case .no: 0
        case .preferibilmente: 0.5
        case .forte: 1_000
        }
    }

    /// Algoritmo ungherese (versione con potenziali, O(n³)) su una matrice quadrata.
    /// Le celle nil sono vietate. Restituisce per ogni riga la colonna assegnata, oppure nil se non
    /// esiste un assegnamento completo che usi solo celle ammesse.
    static func assegnamentoCostoMinimo(_ costo: [[Double?]]) -> [Int]? {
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

    /// Penalità di ogni coppia donatore → destinatario in base allo storico: ogni estrazione passata
    /// in cui la coppia è comparsa aggiunge 0.5^(anniFa - 1), dove le estrazioni sono contate dalla più
    /// recente (1 = l'ultima). Ripetizioni recenti e frequenti pesano di più, quelle vecchie sfumano.
    static func penalitaStorico(_ estrazioni: [Estrazione]) -> [Coppia: Double] {
        var penalita: [Coppia: Double] = [:]
        for (indice, estrazione) in estrazioni.sorted(by: { $0.data > $1.data }).enumerated() {
            let peso = pow(0.5, Double(indice))
            for coppia in estrazione.coppie {
                penalita[coppia, default: 0] += peso
            }
        }
        return penalita
    }
}
