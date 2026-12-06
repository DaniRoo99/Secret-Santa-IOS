import Foundation

enum Route: Hashable {
    case gruppo(UUID)
    case escludi(UUID)
    case profilo
    case partecipanti
    case esclusioni
    case invia
}
