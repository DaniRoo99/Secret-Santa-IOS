import Foundation

/// Quanto evitare di ripetere gli abbinamenti degli anni passati.
nonisolated enum PoliticaRipetizioni: String, Codable, CaseIterable, Identifiable, Sendable {
    case no, preferibilmente, forte
    var id: String { rawValue }
}
