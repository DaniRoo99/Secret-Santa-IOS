import Foundation

/// Un'estrazione confermata (tutte le mail inviate). Le coppie non vengono mai mostrate
/// nell'app: servono solo per evitare di ripetere gli stessi abbinamenti negli anni.
nonisolated struct Estrazione: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    var data: Date
    var coppie: [Coppia]
}
