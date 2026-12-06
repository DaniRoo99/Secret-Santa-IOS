import Foundation
import Testing
@testable import SecretSantaCore

@Suite("Partecipante")
struct PartecipanteTests {
    @Test("Stessa mail o stesso telefono significa la stessa persona")
    func duplicati() {
        let anna = Partecipante("Anna", "Rossi", "anna@example.com", "3331111111", "avatar_1")
        let stessaMail = Partecipante("A.", "R.", "anna@example.com", "3339999999", "avatar_2")
        let stessoTelefono = Partecipante("Anna", "Rossi", "altra@example.com", "3331111111", "avatar_3")
        let diversa = Partecipante("Marco", "Bianchi", "marco@example.com", "3332222222", "avatar_4")
        #expect(anna.sembraLaStessaPersona(di: stessaMail))
        #expect(anna.sembraLaStessaPersona(di: stessoTelefono))
        #expect(!anna.sembraLaStessaPersona(di: diversa))
    }

    @Test("Modificare una copia non cambia l'originale e l'id resta lo stesso")
    func valoriIndipendenti() {
        let originale = Partecipante("Anna", "Rossi", "anna@example.com", "3331111111", "avatar_1")
        var copia = originale
        copia.nome = "Anita"
        #expect(originale.nome == "Anna")
        #expect(copia.id == originale.id)
        #expect(copia != originale)
    }

    @Test("Si salva e si rilegge con gli stessi campi")
    func roundTripJSON() throws {
        let anna = Partecipante("Anna", "Rossi", "anna@example.com", "3331111111", "avatar_1")
        let data = try JSONEncoder().encode(anna)
        #expect(try JSONDecoder().decode(Partecipante.self, from: data) == anna)
        let chiavi = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any]).keys
        #expect(Set(chiavi) == ["id", "nome", "cognome", "mail", "telefono", "avatar"])
    }
}
