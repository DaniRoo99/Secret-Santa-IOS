/// Risultato del tentativo di cambiare l'esclusione di una coppia.
nonisolated enum EsitoEsclusione: Sendable {
    case applicato
    /// La coppia è bloccata automaticamente e non si può modificare.
    case bloccato
    /// Escluderla lascerebbe il donatore senza nessun destinatario.
    case ultimoDestinatario
}
