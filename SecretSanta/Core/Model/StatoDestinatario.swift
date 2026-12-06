import Foundation

/// Un possibile destinatario di un donatore, con il suo stato (ammesso, escluso o bloccato).
nonisolated struct StatoDestinatario: Identifiable, Sendable {
    let ricevente: Partecipante
    let stato: StatoEsclusione

    var id: UUID { ricevente.id }
}
