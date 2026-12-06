import Foundation

/// Assegnazione degli avatar ai partecipanti.
enum AvatarService {
    /// Valore dell'avatar di un partecipante a cui non ne è ancora stato assegnato uno.
    nonisolated static let nonAssegnato = "NOT_ASSIGNED"

    /// Nomi di tutti gli avatar disponibili.
    static func nuovaLista() -> [String] {
        (0..<100).map { "avatar_\($0 + 1)" }
    }

    /// Assegna un avatar casuale (rimuovendolo dalla lista di quelli disponibili).
    static func assegnaAvatarRandom(_ listaAvatar: inout [String]) -> String? {
        guard let index = listaAvatar.indices.randomElement() else { return nil }
        return listaAvatar.remove(at: index)
    }
}
