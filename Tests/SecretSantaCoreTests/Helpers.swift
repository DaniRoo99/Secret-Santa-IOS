import Foundation
@testable import SecretSantaCore

/// Crea `n` partecipanti distinti.
func gruppo(_ n: Int) -> [Partecipante] {
    (0..<n).map { i in
        Partecipante("Nome\(i)", "Cognome\(i)", "p\(i)@example.com", "33300000\(i)", "avatar_\(i + 1)")
    }
}

/// La coppia "il partecipante `i` regala al partecipante `j`".
func coppia(_ lista: [Partecipante], _ i: Int, _ j: Int) -> Coppia {
    Coppia(donatore: lista[i].id, ricevente: lista[j].id)
}

/// Esclude `j` per il donatore `i` usando la stessa logica dello switch dell'app.
@discardableResult
func escludi(_ esclusioni: inout Set<Coppia>, _ lista: [Partecipante], _ i: Int, _ j: Int) -> EsitoEsclusione {
    EsclusioniService.imposta(coppia(lista, i, j), ammessa: false, tra: lista, esclusioni: &esclusioni)
}

/// Mappa indice donatore → indice destinatario di un'estrazione.
func indici(_ lista: [Partecipante], _ accoppiamenti: [Coppia]) -> [Int: Int] {
    var result: [Int: Int] = [:]
    for a in accoppiamenti {
        let i = lista.firstIndex { $0.id == a.donatore }!
        let j = lista.firstIndex { $0.id == a.ricevente }!
        result[i] = j
    }
    return result
}

/// Generatore deterministico (SplitMix64) per test ripetibili.
struct GeneratoreFisso: RandomNumberGenerator {
    var stato: UInt64
    init(seed: UInt64) { stato = seed }

    mutating func next() -> UInt64 {
        stato &+= 0x9E37_79B9_7F4A_7C15
        var z = stato
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
