import Foundation

/// Riga della tabella `profiles`, come arriva da PostgREST.
nonisolated struct ProfiloRow: Decodable, Sendable {
    let id: UUID
    let nome: String
    let cognome: String
    let mail: String
    let telefono: String
    let avatar: String

    var partecipante: Partecipante {
        // Il trigger di registrazione copia nel profilo la foto di Google (un URL): l'app mostra
        // solo i suoi avatar, quindi finché l'utente non ne sceglie uno resta "non assegnato".
        let avatarApp = avatar.hasPrefix("avatar_") ? avatar : AvatarService.nonAssegnato
        return Partecipante(nome, cognome, mail, telefono, avatarApp, id: id)
    }
}
