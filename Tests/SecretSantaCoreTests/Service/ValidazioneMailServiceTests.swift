import Testing
@testable import SecretSantaCore

@Suite("Validazione mail")
struct ValidazioneMailServiceTests {
    @Test("Accetta indirizzi ben formati",
          arguments: ["mario@example.com", "mario.rossi+natale@example.co.uk", "àlex@exämple.it"])
    func valide(mail: String) {
        #expect(ValidazioneMailService.isValida(mail))
    }

    @Test("Rifiuta indirizzi malformati",
          arguments: ["", "mario", "mario@", "@example.com", "mario@example", "mario@@example.com", "ma rio@example.com"])
    func nonValide(mail: String) {
        #expect(!ValidazioneMailService.isValida(mail))
    }
}
