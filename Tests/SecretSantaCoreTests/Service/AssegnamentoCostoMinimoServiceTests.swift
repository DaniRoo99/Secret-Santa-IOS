import Testing
@testable import SecretSantaCore

@Suite("Assegnamento a costo minimo")
struct AssegnamentoCostoMinimoServiceTests {
    /// Minimo per forza bruta su tutte le permutazioni (nil se nessuna è ammessa).
    private func minimoBruto(_ costo: [[Double?]]) -> Double? {
        let n = costo.count
        var migliore: Double?
        var perm = Array(0..<n)
        func visita(_ k: Int) {
            if k == n {
                var somma = 0.0
                for i in 0..<n {
                    guard let c = costo[i][perm[i]] else { return }
                    somma += c
                }
                if migliore == nil || somma < migliore! { migliore = somma }
                return
            }
            for x in k..<n {
                perm.swapAt(k, x)
                visita(k + 1)
                perm.swapAt(k, x)
            }
        }
        visita(0)
        return migliore
    }

    @Test("Matrice vuota")
    func vuota() {
        #expect(AbbinamentiService.assegnamentoCostoMinimo([]) == [])
    }

    @Test("Nessun assegnamento possibile restituisce nil")
    func impossibile() {
        // due righe possono usare solo la colonna 0
        let costo: [[Double?]] = [[1, nil, nil], [1, nil, nil], [nil, 1, 1]]
        #expect(AbbinamentiService.assegnamentoCostoMinimo(costo) == nil)
    }

    @Test("Coincide con la forza bruta su matrici casuali")
    func forzaBruta() {
        var rng = GeneratoreFisso(seed: 42)
        let valori: [Double] = [0, 0.5, 1, 1000]
        for _ in 0..<1500 {
            let n = Int.random(in: 1...6, using: &rng)
            let costo: [[Double?]] = (0..<n).map { i in
                (0..<n).map { j -> Double? in
                    if i == j || Double.random(in: 0..<1, using: &rng) < 0.35 { return nil }
                    return valori.randomElement(using: &rng)! + Double.random(in: 0..<1, using: &rng)
                }
            }
            let atteso = minimoBruto(costo)
            let risultato = AbbinamentiService.assegnamentoCostoMinimo(costo)
            #expect((risultato == nil) == (atteso == nil))
            guard let risultato, let atteso else { continue }
            #expect(Set(risultato).count == n, "ogni colonna usata una volta sola")
            let somma = risultato.enumerated().reduce(0.0) { $0 + costo[$1.offset][$1.element]! }
            #expect(abs(somma - atteso) < 1e-6)
        }
    }
}
