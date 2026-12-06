import Foundation
import Supabase

/// Gruppi e membri salvati nel database Postgres di Supabase. Chi può leggere cosa lo decidono
/// le policy RLS: qui si chiede sempre e solo ciò che l'utente loggato può vedere.
final class SupabaseGruppiOnlineRepository: GruppiOnlineRepository {
    private let client: SupabaseClient

    /// Il gruppo con i profili dei membri (relazione group_members → profiles).
    private static let colonne = """
        id, nome, creator_id, codice_invito, politica_ripetizioni, estratto_il, \
        group_members(profiles(id, nome, cognome, mail, telefono, avatar))
        """

    init(client: SupabaseClient) {
        self.client = client
    }

    func mieiGruppi() async throws -> [GruppoOnline] {
        let righe: [GruppoRow] = try await client.from("groups")
            .select(Self.colonne)
            .order("created_at", ascending: false)
            .execute().value
        return righe.map(\.gruppo)
    }

    func creaGruppo(nome: String) async throws -> GruppoOnline {
        let utente = try await client.auth.session.user
        let creato: IdRow = try await client.from("groups")
            .insert(NuovoGruppoRow(nome: nome, creatorId: utente.id))
            .select("id")
            .single()
            .execute().value
        // Il creatore diventa membro tramite un trigger: si rilegge il gruppo a parte per averlo.
        return try await gruppo(id: creato.id)
    }

    func entra(codice: String) async throws -> GruppoOnline {
        do {
            let id: UUID = try await client.rpc("join_group", params: ["p_code": codice])
                .execute().value
            return try await gruppo(id: id)
        } catch let errore as PostgrestError where errore.message == "invalid_code" {
            throw ErroreGruppi.codiceNonValido
        }
    }

    func rinomina(gruppo: UUID, nome: String) async throws {
        // Come per le cancellazioni, un aggiornamento non permesso non dà errore: si controlla
        // che il database abbia davvero modificato la riga.
        let aggiornati: [IdRow] = try await client.from("groups")
            .update(NuovoNomeRow(nome: nome))
            .eq("id", value: gruppo)
            .select("id")
            .execute().value
        guard !aggiornati.isEmpty else { throw ErroreEliminazione.nessunaRigaEliminata }
    }

    func rimuoviMembro(_ utente: UUID, da gruppo: UUID) async throws {
        // Con le policy RLS una cancellazione non permessa non dà errore ma non cancella nulla:
        // si chiedono indietro le righe eliminate per accorgersene.
        let eliminate: [MembroIdRow] = try await client.from("group_members")
            .delete()
            .eq("group_id", value: gruppo)
            .eq("user_id", value: utente)
            .select("user_id")
            .execute().value
        guard !eliminate.isEmpty else { throw ErroreEliminazione.nessunaRigaEliminata }
    }

    func elimina(gruppo: UUID) async throws {
        // Membri, esclusioni, estrazioni e abbinamenti sono collegati al gruppo con
        // "on delete cascade": eliminare la riga del gruppo cancella tutto il resto.
        let eliminati: [IdRow] = try await client.from("groups")
            .delete()
            .eq("id", value: gruppo)
            .select("id")
            .execute().value
        guard !eliminati.isEmpty else { throw ErroreEliminazione.nessunaRigaEliminata }
    }

    private func gruppo(id: UUID) async throws -> GruppoOnline {
        let riga: GruppoRow = try await client.from("groups")
            .select(Self.colonne)
            .eq("id", value: id)
            .single()
            .execute().value
        return riga.gruppo
    }
}

// MARK: Righe del database

private nonisolated struct IdRow: Decodable, Sendable {
    let id: UUID
}

/// Riga di `group_members` di cui interessa solo sapere che esiste.
private nonisolated struct MembroIdRow: Decodable, Sendable {
    let userId: UUID

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
    }
}

private nonisolated struct NuovoNomeRow: Encodable, Sendable {
    let nome: String
}

private nonisolated struct NuovoGruppoRow: Encodable, Sendable {
    let nome: String
    let creatorId: UUID

    enum CodingKeys: String, CodingKey {
        case nome
        case creatorId = "creator_id"
    }
}

private nonisolated struct MembroRow: Decodable, Sendable {
    let profiles: ProfiloRow
}

private nonisolated struct GruppoRow: Decodable, Sendable {
    let id: UUID
    let nome: String
    let creatorId: UUID
    let codiceInvito: String
    let politicaRipetizioni: String
    let estrattoIl: Date?
    let groupMembers: [MembroRow]

    enum CodingKeys: String, CodingKey {
        case id, nome
        case creatorId = "creator_id"
        case codiceInvito = "codice_invito"
        case politicaRipetizioni = "politica_ripetizioni"
        case estrattoIl = "estratto_il"
        case groupMembers = "group_members"
    }

    var gruppo: GruppoOnline {
        GruppoOnline(
            id: id, nome: nome, creatoreId: creatorId, codiceInvito: codiceInvito,
            politicaRipetizioni: PoliticaRipetizioni(rawValue: politicaRipetizioni) ?? .forte,
            estrattoIl: estrattoIl,
            membri: groupMembers.map(\.profiles.partecipante)
                .sorted { $0.nome.localizedCaseInsensitiveCompare($1.nome) == .orderedAscending })
    }
}
