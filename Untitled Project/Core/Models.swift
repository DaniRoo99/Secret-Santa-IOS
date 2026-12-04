import Foundation
import Observation

/// Un destinatario ammesso per un partecipante (può essere escluso o bloccato).
@Observable
final class Destinatario: Equatable {
    var destinatario: Partecipante
    var enabled: Bool
    var blocked: Bool

    init(_ destinatario: Partecipante, _ enabled: Bool, _ blocked: Bool) {
        self.destinatario = destinatario
        self.enabled = enabled
        self.blocked = blocked
    }

    func copy() -> Destinatario {
        Destinatario(destinatario, enabled, blocked)
    }

    // Stessa semantica dell'originale: stessa mail o stesso telefono
    static func == (lhs: Destinatario, rhs: Destinatario) -> Bool {
        lhs.destinatario.mail == rhs.destinatario.mail || lhs.destinatario.telefono == rhs.destinatario.telefono
    }

    static func createListDestinatariFromPartecipanti(_ partecipanti: [Partecipante]) -> [Destinatario] {
        partecipanti.map { Destinatario($0, true, false) }
    }
}

/// Coppia donatore → destinatario, identificata dagli `id` dei partecipanti.
/// Usata per salvare esclusioni e abbinamenti.
nonisolated struct Coppia: Codable, Hashable, Sendable {
    var donatore: UUID
    var ricevente: UUID
}

@Observable
final class Partecipante: Equatable, Identifiable {
    /// Identità stabile del partecipante: viene salvata con il gruppo e preservata dalle copie.
    let id: UUID
    var nome: String
    var cognome: String
    var mail: String
    var telefono: String
    var avatar: String
    var valorizzato: Bool
    var destinatariAmmessi: [Destinatario] = []
    var ultimoDestinatarioDisponibile: Destinatario?
    var destinatario: Partecipante?

    init(_ nome: String, _ cognome: String, _ mail: String, _ telefono: String, _ avatar: String,
         valorizzato: Bool = true, id: UUID = UUID()) {
        self.id = id
        self.nome = nome
        self.cognome = cognome
        self.mail = mail
        self.telefono = telefono
        self.avatar = avatar
        self.valorizzato = valorizzato
    }

    static func vuoto() -> Partecipante {
        Partecipante("", "", "", "", "", valorizzato: false)
    }

    /// Copia con lo stesso `id`: come nell'originale il `destinatario` non viene copiato.
    static func daUnAltroPartecipante(_ part: Partecipante) -> Partecipante {
        let copia = Partecipante(part.nome, part.cognome, part.mail, part.telefono, part.avatar,
                                 valorizzato: part.valorizzato, id: part.id)
        copia.destinatariAmmessi = part.destinatariAmmessi.map { $0.copy() }
        copia.ultimoDestinatarioDisponibile = part.ultimoDestinatarioDisponibile
        return copia
    }

    func copy() -> Partecipante {
        Partecipante.daUnAltroPartecipante(self)
    }

    func valorizzaPartecipante(_ part: Partecipante, modifica: Bool) {
        nome = part.nome
        cognome = part.cognome
        mail = part.mail
        telefono = part.telefono
        valorizzato = part.valorizzato
        if !modifica {
            avatar = part.avatar
        }
    }

    // Stessa semantica dell'originale: stessa mail o stesso telefono
    static func == (lhs: Partecipante, rhs: Partecipante) -> Bool {
        lhs.mail == rhs.mail || lhs.telefono == rhs.telefono
    }
}
