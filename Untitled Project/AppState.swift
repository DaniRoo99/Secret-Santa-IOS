import SwiftUI
import Observation

enum Route: Hashable {
    case partecipanti
    case esclusioni
    case invia
}

@Observable
final class AppState {
    var path: [Route] = []
    var partecipanti: [Partecipante] = []
    var accoppiamenti: [Partecipante] = []
    var listaAvatar: [String] = AppState.nuovaListaAvatar()

    static func nuovaListaAvatar() -> [String] {
        (0..<100).map { "avatar_\($0 + 1)" }
    }

    /// Ogni volta che si parte da "Inizia" la lista dei partecipanti è vuota.
    func ricomincia() {
        partecipanti = []
        accoppiamenti = []
        listaAvatar = AppState.nuovaListaAvatar()
    }
}
