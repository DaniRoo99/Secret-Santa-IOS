import Foundation
import Testing
@testable import SecretSantaCore

@Suite("Esclusioni")
struct EsclusioniServiceTests {
    private func stato(_ lista: [Partecipante], _ esclusioni: Set<Coppia>, _ i: Int, _ j: Int) -> StatoEsclusione {
        EsclusioniService.stati(di: lista[i], tra: lista, esclusioni: esclusioni)
            .first { $0.ricevente.id == lista[j].id }!.stato
    }

    @Test("Nessuno ha sé stesso tra i possibili destinatari")
    func nienteAutoRegalo() {
        let lista = gruppo(5)
        for p in lista {
            let stati = EsclusioniService.stati(di: p, tra: lista, esclusioni: [])
            #expect(stati.count == 4)
            #expect(!stati.contains { $0.ricevente.id == p.id })
            #expect(stati.allSatisfy { $0.stato == .ammesso })
        }
    }

    @Test("I possibili destinatari restano nell'ordine della lista")
    func ordine() {
        let lista = gruppo(4)
        let stati = EsclusioniService.stati(di: lista[2], tra: lista, esclusioni: [])
        #expect(stati.map(\.ricevente.id) == [lista[0].id, lista[1].id, lista[3].id])
    }

    @Test("Non si può escludere l'ultimo destinatario rimasto")
    func ultimoDestinatario() {
        let lista = gruppo(3)
        var esclusioni = Set<Coppia>()
        #expect(escludi(&esclusioni, lista, 0, 1) == .applicato)
        #expect(escludi(&esclusioni, lista, 0, 2) == .ultimoDestinatario)
        #expect(esclusioni == [coppia(lista, 0, 1)])
        #expect(stato(lista, esclusioni, 0, 2) == .ammesso)
    }

    @Test("Quando a un donatore resta un solo destinatario, gli altri non possono più regalargli")
    func blocco() {
        let lista = gruppo(4)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 1)
        escludi(&esclusioni, lista, 0, 2)
        // a 0 resta solo 3: nessun altro può più regalare a 3
        #expect(stato(lista, esclusioni, 1, 3) == .bloccato)
        #expect(stato(lista, esclusioni, 2, 3) == .bloccato)
        #expect(stato(lista, esclusioni, 0, 3) == .ammesso)
        // una coppia bloccata non si può modificare
        #expect(EsclusioniService.imposta(coppia(lista, 1, 3), ammessa: true, tra: lista, esclusioni: &esclusioni) == .bloccato)
        #expect(EsclusioniService.imposta(coppia(lista, 1, 3), ammessa: false, tra: lista, esclusioni: &esclusioni) == .bloccato)
    }

    @Test("Riammettendo un destinatario i blocchi spariscono")
    func sblocco() {
        let lista = gruppo(4)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 1)
        escludi(&esclusioni, lista, 0, 2)
        #expect(EsclusioniService.imposta(coppia(lista, 0, 1), ammessa: true, tra: lista, esclusioni: &esclusioni) == .applicato)
        #expect(stato(lista, esclusioni, 1, 3) == .ammesso)
        #expect(stato(lista, esclusioni, 2, 3) == .ammesso)
    }

    @Test("Il blocco si propaga oltre il primo livello")
    func bloccoACascata() {
        let lista = gruppo(5)
        var esclusioni = Set<Coppia>()
        // 0 può regalare solo a 4 → nessun altro può regalare a 4
        for j in 1...3 { escludi(&esclusioni, lista, 0, j) }
        // 1 ha già perso 4; escludendo anche 0 e 2 gli resta solo 3 → 3 si blocca per tutti gli altri
        escludi(&esclusioni, lista, 1, 0)
        escludi(&esclusioni, lista, 1, 2)
        #expect(stato(lista, esclusioni, 1, 4) == .bloccato)
        #expect(stato(lista, esclusioni, 2, 3) == .bloccato)
        #expect(stato(lista, esclusioni, 4, 3) == .bloccato)
        #expect(stato(lista, esclusioni, 1, 3) == .ammesso)
    }

    @Test("Una coppia esclusa dall'utente e anche bloccata resta modificabile")
    func esclusaEBloccata() {
        let lista = gruppo(5)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 1, 4)                     // scelta dell'utente
        for j in 1...3 { escludi(&esclusioni, lista, 0, j) }  // ora 4 è bloccato anche per 1
        #expect(EsclusioniService.bloccate(tra: lista, esclusioni: esclusioni).contains(coppia(lista, 1, 4)))
        #expect(stato(lista, esclusioni, 1, 4) == .escluso)
        // riammettendola resta solo bloccata, e a quel punto non si può più cambiare
        #expect(EsclusioniService.imposta(coppia(lista, 1, 4), ammessa: true, tra: lista, esclusioni: &esclusioni) == .applicato)
        #expect(stato(lista, esclusioni, 1, 4) == .bloccato)
        #expect(EsclusioniService.imposta(coppia(lista, 1, 4), ammessa: false, tra: lista, esclusioni: &esclusioni) == .bloccato)
    }

    @Test("In un gruppo da 3 una sola esclusione blocca il resto, ma la coppia esclusa resta modificabile")
    func gruppoDaTre() {
        let lista = gruppo(3)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 1)
        #expect(stato(lista, esclusioni, 0, 1) == .escluso)
        #expect(stato(lista, esclusioni, 1, 2) == .bloccato)
        #expect(EsclusioniService.imposta(coppia(lista, 0, 1), ammessa: true, tra: lista, esclusioni: &esclusioni) == .applicato)
        #expect(esclusioni.isEmpty)
    }

    @Test("Il blocco non è mai salvato: le esclusioni sono solo quelle scelte dall'utente")
    func soloEsclusioniDellUtente() {
        let lista = gruppo(4)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 1)
        escludi(&esclusioni, lista, 0, 2)
        #expect(esclusioni == [coppia(lista, 0, 1), coppia(lista, 0, 2)])
        #expect(EsclusioniService.bloccate(tra: lista, esclusioni: esclusioni)
                == [coppia(lista, 1, 3), coppia(lista, 2, 3)])
    }

    @Test("Aggiungere un partecipante mantiene le esclusioni esistenti")
    func mantieniDopoAggiunta() {
        var lista = gruppo(3)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 1)
        lista.append(Partecipante("Nuovo", "X", "nuovo@example.com", "3339999999", "avatar_50"))
        esclusioni = EsclusioniService.ripulisci(esclusioni, tra: lista)
        #expect(stato(lista, esclusioni, 0, 1) == .escluso)
        #expect(stato(lista, esclusioni, 0, 3) == .ammesso)
        #expect(EsclusioniService.stati(di: lista[3], tra: lista, esclusioni: esclusioni).count == 3)
    }

    @Test("Togliendo un partecipante spariscono le esclusioni che lo riguardano")
    func ripulisciDopoRimozione() {
        var lista = gruppo(4)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 1)
        escludi(&esclusioni, lista, 2, 3)
        let rimosso = lista.remove(at: 1)
        let ripulite = EsclusioniService.ripulisci(esclusioni, tra: lista)
        #expect(ripulite == [Coppia(donatore: lista[1].id, ricevente: lista[2].id)])
        #expect(!ripulite.contains { $0.donatore == rimosso.id || $0.ricevente == rimosso.id })
    }

    @Test("Esclusioni con partecipanti sconosciuti vengono ignorate")
    func ignoraSconosciuti() {
        let lista = gruppo(4)
        let valide: Set<Coppia> = [coppia(lista, 0, 1)]
        let sporche = valide.union([Coppia(donatore: lista[1].id, ricevente: UUID()), Coppia(donatore: UUID(), ricevente: lista[2].id)])
        #expect(EsclusioniService.ripulisci(sporche, tra: lista) == valide)
    }

    @Test("Un donatore che escluderebbe tutti gli altri perde le sue esclusioni")
    func nessunoSenzaDestinatari() {
        let lista = gruppo(3)
        let tutte: Set<Coppia> = [coppia(lista, 0, 1), coppia(lista, 0, 2), coppia(lista, 1, 2)]
        #expect(EsclusioniService.ripulisci(tutte, tra: lista) == [coppia(lista, 1, 2)])
    }

    @Test("Eliminare tutte le esclusioni ripristina ogni destinatario")
    func azzera() {
        let lista = gruppo(4)
        var esclusioni = Set<Coppia>()
        escludi(&esclusioni, lista, 0, 1)
        escludi(&esclusioni, lista, 0, 2)
        esclusioni = []
        #expect(lista.allSatisfy { p in
            EsclusioniService.stati(di: p, tra: lista, esclusioni: esclusioni).allSatisfy { $0.stato == .ammesso }
        })
    }
}
