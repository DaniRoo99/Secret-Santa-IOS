/// Cosa può fare un donatore verso un possibile destinatario.
nonisolated enum StatoEsclusione: Sendable {
    /// Può regalargli.
    case ammesso
    /// L'utente ha escluso la coppia.
    case escluso
    /// Non può regalargli perché quel destinatario è l'unico rimasto a un altro donatore.
    case bloccato
}
