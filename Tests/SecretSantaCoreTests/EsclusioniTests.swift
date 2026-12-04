import Foundation
import Testing
@testable import SecretSantaCore

@Suite("Esclusioni")
struct EsclusioniTests {
    private func dest(_ lista: [Partecipante], _ i: Int, _ j: Int) -> Destinatario {
        lista[i].destinatariAmmessi.first { $0.destinatario.id == lista[j].id }!
    }

    @Test("Nessuno ha sé stesso tra i destinatari ammessi")
    func nienteAutoRegalo() {
        let lista = gruppo(5)
        for p in lista {
            #expect(p.destinatariAmmessi.count == 4)
            #expect(!p.destinatariAmmessi.contains { $0.destinatario.id == p.id })
        }
    }

    @Test("Non si può escludere l'ultimo destinatario rimasto")
    func ultimoDestinatario() {
        let lista = gruppo(3)
        #expect(escludi(lista, 0, 1))
        #expect(!escludi(lista, 0, 2))
        #expect(dest(lista, 0, 2).enabled)
    }

    @Test("Quando resta un solo destinatario viene bloccato agli altri, e sbloccato riattivandone uno")
    func bloccoESblocco() {
        let lista = gruppo(4)
        escludi(lista, 0, 1)
        escludi(lista, 0, 2)
        // a 0 resta solo 3: nessun altro può più regalare a 3
        #expect(dest(lista, 1, 3).blocked && !dest(lista, 1, 3).enabled)
        #expect(dest(lista, 2, 3).blocked && !dest(lista, 2, 3).enabled)
        // un destinatario bloccato non si può modificare
        #expect(!cambiaStatoDestinatario(dest(lista, 1, 3), di: lista[1], true, lista: lista))

        // riattivo 0 → 1: 3 torna disponibile per gli altri
        #expect(cambiaStatoDestinatario(dest(lista, 0, 1), di: lista[0], true, lista: lista))
        #expect(!dest(lista, 1, 3).blocked && dest(lista, 1, 3).enabled)
    }

    @Test("Solo le esclusioni dell'utente vengono salvate, non i blocchi automatici")
    func esclusioniSalvate() {
        let lista = gruppo(4)
        escludi(lista, 0, 1)
        escludi(lista, 0, 2)
        let salvate = Set(esclusioniUtente(lista))
        #expect(salvate == [Coppia(donatore: lista[0].id, ricevente: lista[1].id),
                            Coppia(donatore: lista[0].id, ricevente: lista[2].id)])
    }

    @Test("Aggiungere un partecipante mantiene le esclusioni esistenti")
    func mantieniDopoAggiunta() {
        var lista = gruppo(3)
        escludi(lista, 0, 1)
        lista.append(Partecipante("Nuovo", "X", "nuovo@example.com", "3339999999", "avatar_50"))
        aggiornaDestinatariAmmessi(lista)
        #expect(!dest(lista, 0, 1).enabled)
        #expect(dest(lista, 0, 3).enabled)
        #expect(lista[3].destinatariAmmessi.count == 3)
    }

    @Test("Eliminare tutte le esclusioni ripristina ogni destinatario")
    func azzera() {
        let lista = gruppo(4)
        escludi(lista, 0, 1)
        escludi(lista, 0, 2)
        aggiornaDestinatariAmmessi(lista, mantieniEsclusioni: false)
        #expect(!areThereEsclusioni(lista))
        #expect(lista.allSatisfy { p in p.destinatariAmmessi.allSatisfy { $0.enabled && !$0.blocked } })
    }

    @Test("Le esclusioni salvate si riapplicano, ignorando partecipanti non più presenti")
    func riapplica() {
        let lista = gruppo(4)
        escludi(lista, 0, 1)
        escludi(lista, 2, 3)
        var salvate = esclusioniUtente(lista)
        salvate.append(Coppia(donatore: lista[1].id, ricevente: UUID()))

        let nuova = lista.map { $0.copy() }
        aggiornaDestinatariAmmessi(nuova, mantieniEsclusioni: false)
        applicaEsclusioni(salvate, a: nuova)
        #expect(Set(esclusioniUtente(nuova)) == Set(esclusioniUtente(lista)))
    }

    @Test("Le copie mantengono lo stesso id")
    func copieStabili() {
        let p = gruppo(2)[0]
        #expect(p.copy().id == p.id)
        #expect(Partecipante.daUnAltroPartecipante(p).id == p.id)
    }

    @Test("L'avatar scelto viene rimosso e anche l'ultimo della lista può uscire")
    func avatar() {
        var lista = ["a", "b"]
        var usciti = Set<String>()
        for _ in 0..<200 {
            var copia = lista
            usciti.insert(assegnaAvatarRandom(&copia)!)
            #expect(copia.count == 1)
        }
        #expect(usciti == ["a", "b"])
        lista = []
        #expect(assegnaAvatarRandom(&lista) == nil)
    }
}
