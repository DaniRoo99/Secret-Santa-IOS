import Foundation

/// Il destinatario del regalo dell'utente loggato in una certa estrazione di un gruppo online.
nonisolated struct MioAbbinamento: Hashable, Sendable {
    /// Id dell'utente a cui fare il regalo.
    let ricevente: UUID
    let data: Date
}
