import Foundation
import Supabase

/// Estrazioni salvate in `draws` e `assignments`. Si scrive solo tramite la funzione `save_draw`,
/// che controlla che chi chiama sia il creatore e che l'estrazione rispetti membri ed esclusioni.
final class SupabaseEstrazioniOnlineRepository: EstrazioniOnlineRepository {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func salva(_ coppie: [Coppia], gruppo: UUID) async throws {
        let params = SalvaEstrazioneParams(
            gruppo: gruppo,
            coppie: coppie.map { CoppiaRow(giver: $0.donatore, receiver: $0.ricevente) })
        try await client.rpc("save_draw", params: params).execute()
    }

    func mieiAbbinamenti(gruppo: UUID) async throws -> [MioAbbinamento] {
        // Le policy restituiscono solo le righe in cui l'utente è il donatore.
        let righe: [AbbinamentoRow] = try await client.from("assignments")
            .select("receiver_id, draws!inner(group_id, created_at)")
            .eq("draws.group_id", value: gruppo)
            .execute().value
        return righe
            .map { MioAbbinamento(ricevente: $0.receiverId, data: $0.draws.createdAt) }
            .sorted { $0.data > $1.data }
    }
}

private nonisolated struct CoppiaRow: Encodable, Sendable {
    let giver: UUID
    let receiver: UUID
}

private nonisolated struct SalvaEstrazioneParams: Encodable, Sendable {
    let gruppo: UUID
    let coppie: [CoppiaRow]

    enum CodingKeys: String, CodingKey {
        case gruppo = "p_group"
        case coppie = "p_pairs"
    }
}

private nonisolated struct AbbinamentoRow: Decodable, Sendable {
    let receiverId: UUID
    let draws: EstrazioneRow

    enum CodingKeys: String, CodingKey {
        case receiverId = "receiver_id"
        case draws
    }
}

private nonisolated struct EstrazioneRow: Decodable, Sendable {
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case createdAt = "created_at"
    }
}
