import Foundation
import Testing
@testable import SecretSantaCore

@Suite("Estrazione")
struct AbbinamentiServiceTests {
    @Test("Meno di due partecipanti: nessuna estrazione")
    func troppoPochi() {
        #expect(AbbinamentiService.creaAccoppiamenti([]) == nil)
        #expect(AbbinamentiService.creaAccoppiamenti(gruppo(1)) == nil)
    }

    @Test("Ogni partecipante regala e riceve esattamente una volta, mai a sé stesso",
          arguments: [2, 3, 5, 10, 40, 100])
    func permutazioneValida(n: Int) throws {
        let lista = gruppo(n)
        let risultato = try #require(AbbinamentiService.creaAccoppiamenti(lista))
        let mappa = indici(lista, risultato)
        #expect(mappa.count == n)
        #expect(Set(mappa.values).count == n)
        #expect(mappa.allSatisfy { $0.key != $0.value })
    }

    @Test("Restituisce una coppia per partecipante, nell'ordine della lista")
    func unaCoppiaPerPartecipante() throws {
        let lista = gruppo(4)
        let risultato = try #require(AbbinamentiService.creaAccoppiamenti(lista))
        #expect(risultato.map(\.donatore) == lista.map(\.id))
        #expect(Set(risultato.map(\.ricevente)) == Set(lista.map(\.id)))
    }

    @Test("Le esclusioni vengono sempre rispettate")
    func rispettaEsclusioni() throws {
        let lista = gruppo(5)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 1)
        escludi(&esclusioni, lista, 0, 2)
        escludi(&esclusioni, lista, 3, 4)
        for _ in 0..<200 {
            let mappa = indici(lista, try #require(AbbinamentiService.creaAccoppiamenti(lista, esclusioni: esclusioni)))
            #expect(mappa[0] != 1 && mappa[0] != 2)
            #expect(mappa[3] != 4)
        }
    }

    @Test("Trova l'unica estrazione possibile (dove l'algoritmo greedy falliva)")
    func unicaSoluzione() throws {
        // 0 può regalare solo a 1, 1 solo a 2, 2 solo a 3, 3 solo a 0
        let lista = gruppo(4)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 2); escludi(&esclusioni, lista, 0, 3)
        escludi(&esclusioni, lista, 1, 0); escludi(&esclusioni, lista, 1, 3)
        escludi(&esclusioni, lista, 2, 0); escludi(&esclusioni, lista, 2, 1)
        for _ in 0..<50 {
            let mappa = indici(lista, try #require(AbbinamentiService.creaAccoppiamenti(lista, esclusioni: esclusioni)))
            #expect(mappa == [0: 1, 1: 2, 2: 3, 3: 0])
        }
    }

    @Test("Con esclusioni incompatibili restituisce nil")
    func impossibile() {
        let lista = gruppo(3)
        // forzo 0 → 1 e 2 → 1: il destinatario 1 dovrebbe ricevere due regali
        let esclusioni: Set<Coppia> = [coppia(lista, 0, 2), coppia(lista, 2, 0)]
        #expect(AbbinamentiService.creaAccoppiamenti(lista, esclusioni: esclusioni) == nil)
    }

    @Test("Tutte le estrazioni possibili hanno probabilità non nulla")
    func casualita() throws {
        let lista = gruppo(4)
        var viste = Set<[Int: Int]>()
        for _ in 0..<500 {
            viste.insert(indici(lista, try #require(AbbinamentiService.creaAccoppiamenti(lista))))
        }
        // 4 persone: 9 permutazioni senza punti fissi
        #expect(viste.count == 9)
    }
}

@Suite("Storico e ripetizioni")
struct StoricoTests {
    private func estrazione(_ lista: [Partecipante], _ mappa: [Int: Int], giorniFa: Double) -> Estrazione {
        Estrazione(data: Date(timeIntervalSinceNow: -giorniFa * 86_400),
                   coppie: mappa.map { Coppia(donatore: lista[$0.key].id, ricevente: lista[$0.value].id) })
    }

    @Test("La penalità si dimezza a ogni estrazione più vecchia e si somma")
    func penalita() {
        let lista = gruppo(3)
        let a = Coppia(donatore: lista[0].id, ricevente: lista[1].id)
        let b = Coppia(donatore: lista[0].id, ricevente: lista[2].id)
        let storico = [
            estrazione(lista, [0: 1], giorniFa: 365),
            estrazione(lista, [0: 2], giorniFa: 730),
            estrazione(lista, [0: 1], giorniFa: 1095),
        ]
        let p = AbbinamentiService.penalitaStorico(storico)
        #expect(p[a] == 1 + 0.25)
        #expect(p[b] == 0.5)
    }

    @Test("Con .forte l'ultima estrazione non si ripete se esiste un'alternativa")
    func forteEvitaRipetizioni() throws {
        let lista = gruppo(6)
        let ultima: [Int: Int] = [0: 1, 1: 2, 2: 3, 3: 4, 4: 5, 5: 0]
        let penalita = AbbinamentiService.penalitaStorico([estrazione(lista, ultima, giorniFa: 365)])
        for _ in 0..<200 {
            let mappa = indici(lista, try #require(AbbinamentiService.creaAccoppiamenti(lista, penalita: penalita, politica: .forte)))
            #expect(mappa.allSatisfy { ultima[$0.key] != $0.value })
        }
    }

    @Test("Lo storico non prevale sulle esclusioni né rende impossibile l'estrazione")
    func esclusioniPrevalgono() throws {
        // in 3 persone esistono solo due cicli; escludendo l'altro, resta solo quello dell'anno scorso
        let lista = gruppo(3)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 2)
        let ultima: [Int: Int] = [0: 1, 1: 2, 2: 0]
        let penalita = AbbinamentiService.penalitaStorico([estrazione(lista, ultima, giorniFa: 365)])
        let mappa = indici(lista, try #require(AbbinamentiService.creaAccoppiamenti(lista, esclusioni: esclusioni,
                                                                                   penalita: penalita, politica: .forte)))
        #expect(mappa == ultima)
    }

    @Test("Con .no lo storico viene ignorato")
    func nessunaPreferenza() throws {
        let lista = gruppo(3)
        let ultima: [Int: Int] = [0: 1, 1: 2, 2: 0]
        let penalita = AbbinamentiService.penalitaStorico([estrazione(lista, ultima, giorniFa: 365)])
        var ripetute = 0
        for _ in 0..<400 {
            let mappa = indici(lista, try #require(AbbinamentiService.creaAccoppiamenti(lista, penalita: penalita, politica: .no)))
            if mappa == ultima { ripetute += 1 }
        }
        // due cicli equiprobabili: circa 200 su 400
        #expect((120...280).contains(ripetute))
    }

    @Test("Con .preferibilmente le ripetizioni sono rare ma possibili")
    func preferibilmente() throws {
        let lista = gruppo(4)
        let ultima: [Int: Int] = [0: 1, 1: 2, 2: 3, 3: 0]
        let penalita = AbbinamentiService.penalitaStorico([estrazione(lista, ultima, giorniFa: 365)])
        var coppieRipetute = 0
        let prove = 1000
        for _ in 0..<prove {
            let mappa = indici(lista, try #require(AbbinamentiService.creaAccoppiamenti(lista, penalita: penalita,
                                                                    politica: .preferibilmente)))
            coppieRipetute += mappa.filter { ultima[$0.key] == $0.value }.count
        }
        let media = Double(coppieRipetute) / Double(prove)
        // senza storico la media sarebbe 1; la simulazione di riferimento dà circa 0.39
        #expect(media > 0.1 && media < 0.7)
    }
}
