import Foundation
import Supabase

/// Esclusioni salvate nella tabella `exclusions` di Supabase. Le policy RLS fanno sì che ognuno
/// possa scrivere solo le proprie righe e che il creatore le possa leggere tutte.
final class SupabaseEsclusioniOnlineRepository: EsclusioniOnlineRepository {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func esclusioni(gruppo: UUID) async throws -> Set<Coppia> {
        let righe: [EsclusioneRow] = try await client.from("exclusions")
            .select("giver_id, receiver_id")
            .eq("group_id", value: gruppo)
            .execute().value
        return Set(righe.map { Coppia(donatore: $0.giverId, ricevente: $0.receiverId) })
    }

    func aggiungi(_ coppia: Coppia, gruppo: UUID) async throws {
        try await client.from("exclusions")
            .insert(NuovaEsclusioneRow(groupId: gruppo, giverId: coppia.donatore,
                                       receiverId: coppia.ricevente))
            .execute()
    }

    func rimuovi(_ coppia: Coppia, gruppo: UUID) async throws {
        try await client.from("exclusions")
            .delete()
            .eq("group_id", value: gruppo)
            .eq("giver_id", value: coppia.donatore)
            .eq("receiver_id", value: coppia.ricevente)
            .execute()
    }
}

private nonisolated struct EsclusioneRow: Decodable, Sendable {
    let giverId: UUID
    let receiverId: UUID

    enum CodingKeys: String, CodingKey {
        case giverId = "giver_id"
        case receiverId = "receiver_id"
    }
}

private nonisolated struct NuovaEsclusioneRow: Encodable, Sendable {
    let groupId: UUID
    let giverId: UUID
    let receiverId: UUID

    enum CodingKeys: String, CodingKey {
        case groupId = "group_id"
        case giverId = "giver_id"
        case receiverId = "receiver_id"
    }
}
