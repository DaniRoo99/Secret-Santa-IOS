import Foundation
import Supabase

enum SupabaseClientProvider {
    /// Crea il client condiviso da tutti i servizi che parlano con Supabase.
    static func creaClient() -> SupabaseClient {
        let configurazione = AppConfig.corrente
        return SupabaseClient(
            supabaseURL: configurazione.supabaseURL,
            supabaseKey: configurazione.supabasePublishableKey,
            options: SupabaseClientOptions(
                auth: .init(
                    redirectToURL: configurazione.redirectURL,
                    // Emette subito la sessione salvata, senza aspettare il rinnovo del token.
                    emitLocalSessionAsInitialSession: true)))
    }
}
