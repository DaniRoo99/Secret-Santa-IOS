import Testing
@testable import SecretSantaCore

@Suite("Avatar")
struct AvatarServiceTests {
    @Test("La lista contiene 100 avatar distinti")
    func nuovaLista() {
        let lista = AvatarService.nuovaLista()
        #expect(lista.count == 100)
        #expect(Set(lista).count == 100)
        #expect(lista.first == "avatar_1")
        #expect(lista.last == "avatar_100")
    }

    @Test("L'avatar scelto viene rimosso e anche l'ultimo della lista può uscire")
    func assegna() {
        var lista = ["a", "b"]
        var usciti = Set<String>()
        for _ in 0..<200 {
            var copia = lista
            usciti.insert(AvatarService.assegnaAvatarRandom(&copia)!)
            #expect(copia.count == 1)
        }
        #expect(usciti == ["a", "b"])
        lista = []
        #expect(AvatarService.assegnaAvatarRandom(&lista) == nil)
    }
}
