import Foundation

/// Una persona che partecipa al Secret Santa.
nonisolated struct Partecipante: Identifiable, Hashable, Codable, Sendable {
    /// Identità stabile: viene salvata con il gruppo e non cambia quando i dati vengono modificati.
    let id: UUID
    var nome: String
    var cognome: String
    var mail: String
    var telefono: String
    var avatar: String

    init(_ nome: String, _ cognome: String, _ mail: String, _ telefono: String, _ avatar: String,
         id: UUID = UUID()) {
        self.id = id
        self.nome = nome
        self.cognome = cognome
        self.mail = mail
        self.telefono = telefono
        self.avatar = avatar
    }

    /// Stessa mail o stesso telefono: serve a impedire di inserire due volte la stessa persona.
    func sembraLaStessaPersona(di altro: Partecipante) -> Bool {
        mail == altro.mail || telefono == altro.telefono
    }
}
