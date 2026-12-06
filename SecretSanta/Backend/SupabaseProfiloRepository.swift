import Foundation
import Supabase

/// Profilo dell'utente loggato nella tabella `profiles` di Supabase.
final class SupabaseProfiloRepository: ProfiloRepository {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func mio() async throws -> Partecipante {
        let utente = try await client.auth.session.user
        let riga: ProfiloRow = try await client.from("profiles")
            .select("id, nome, cognome, mail, telefono, avatar")
            .eq("id", value: utente.id)
            .single()
            .execute().value
        return riga.partecipante
    }

    func aggiorna(_ profilo: Partecipante) async throws {
        let avatar = profilo.avatar == AvatarService.nonAssegnato ? "" : profilo.avatar
        try await client.from("profiles")
            .update(AggiornaProfiloRow(nome: profilo.nome, cognome: profilo.cognome,
                                       telefono: profilo.telefono, avatar: avatar))
            .eq("id", value: profilo.id)
            .execute()
    }
}

private nonisolated struct AggiornaProfiloRow: Encodable, Sendable {
    let nome: String
    let cognome: String
    let telefono: String
    let avatar: String
}
