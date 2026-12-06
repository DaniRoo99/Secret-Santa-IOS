import Foundation
import Testing
@testable import SecretSantaCore

/// Mail sender finto: registra i mittenti e può far fallire l'invio dal n-esimo in poi.
@MainActor
final class MailSenderFinto: MailSenderService {
    private(set) var consegnate: [String] = []
    private(set) var destinatari: [String] = []
    var fallisceDalNumero: Int?

    func invia(mittente: String, mailMittente: String, destinatario: String) async -> Bool {
        if let limite = fallisceDalNumero, consegnate.count >= limite { return false }
        consegnate.append(mittente)
        destinatari.append(destinatario)
        return true
    }
}

@Suite("Invio mail")
@MainActor
struct InvioMailServiceTests {
    private func estrazione(_ n: Int) -> (lista: [Partecipante], coppie: [Coppia]) {
        let lista = gruppo(n)
        return (lista, AbbinamentiService.creaAccoppiamenti(lista)!)
    }

    @Test("Invia una mail a ogni partecipante, con il nome del destinatario")
    func inviaTutte() async {
        let sender = MailSenderFinto()
        let (lista, coppie) = estrazione(4)
        var inviate: [UUID] = []

        let esito = await InvioMailService(sender: sender)
            .invia(coppie, tra: lista, giaInviate: []) { inviate.append($0) }

        let perId = Dictionary(uniqueKeysWithValues: lista.map { ($0.id, $0) })
        #expect(esito)
        #expect(sender.consegnate == coppie.map { perId[$0.donatore]!.nome })
        #expect(sender.destinatari == coppie.map { "\(perId[$0.ricevente]!.nome) \(perId[$0.ricevente]!.cognome)" })
        #expect(inviate == coppie.map(\.donatore))
    }

    @Test("Si ferma alla prima mail non consegnata e ricorda quelle già partite")
    func siFermaAlPrimoErrore() async {
        let sender = MailSenderFinto()
        sender.fallisceDalNumero = 2
        let (lista, coppie) = estrazione(4)
        var inviate: [UUID] = []

        let esito = await InvioMailService(sender: sender)
            .invia(coppie, tra: lista, giaInviate: []) { inviate.append($0) }

        #expect(!esito)
        #expect(sender.consegnate.count == 2)
        #expect(inviate == Array(coppie.prefix(2)).map(\.donatore))
    }

    @Test("Un nuovo tentativo non rimanda le mail già consegnate")
    func ritentaSenzaDuplicati() async {
        let sender = MailSenderFinto()
        let (lista, coppie) = estrazione(4)
        let giaInviate = Set(coppie.prefix(2).map(\.donatore))

        let esito = await InvioMailService(sender: sender)
            .invia(coppie, tra: lista, giaInviate: giaInviate) { _ in }

        let perId = Dictionary(uniqueKeysWithValues: lista.map { ($0.id, $0) })
        #expect(esito)
        #expect(sender.consegnate == Array(coppie.suffix(2)).map { perId[$0.donatore]!.nome })
    }

    @Test("Se un partecipante dell'abbinamento non esiste più l'invio fallisce")
    func partecipanteMancante() async {
        let sender = MailSenderFinto()
        let (lista, coppie) = estrazione(3)

        let esito = await InvioMailService(sender: sender)
            .invia(coppie, tra: Array(lista.dropFirst()), giaInviate: []) { _ in }

        #expect(!esito)
    }
}
