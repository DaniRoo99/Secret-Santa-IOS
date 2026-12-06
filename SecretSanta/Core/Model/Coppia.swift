import Foundation

/// Coppia donatore → destinatario, identificata dagli `id` dei partecipanti.
/// Usata per salvare esclusioni e abbinamenti.
nonisolated struct Coppia: Codable, Hashable, Sendable {
    var donatore: UUID
    var ricevente: UUID
}
