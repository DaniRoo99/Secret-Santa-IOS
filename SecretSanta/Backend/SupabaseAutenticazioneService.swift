import AuthenticationServices
import Foundation
import Supabase

/// Accesso tramite Supabase Auth, con Google come provider (flusso OAuth nel browser di sistema).
final class SupabaseAutenticazioneService: AutenticazioneService {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func accediConGoogle() async throws -> UtenteAutenticato {
        do {
            // "select_account" fa mostrare sempre a Google la scelta dell'account: senza, dopo il
            // logout il browser di sistema rientrerebbe da solo con l'ultimo account usato.
            let sessione = try await client.auth.signInWithOAuth(
                provider: .google, redirectTo: AppConfig.corrente.redirectURL,
                queryParams: [(name: "prompt", value: "select_account")])
            return Self.utente(da: sessione.user)
        } catch let errore as ASWebAuthenticationSessionError where errore.code == .canceledLogin {
            throw ErroreAutenticazione.annullato
        }
    }

    func esci() async throws {
        try await client.auth.signOut()
    }

    func cambiamenti() -> AsyncStream<UtenteAutenticato?> {
        let eventi = client.auth.authStateChanges
        return AsyncStream { continuazione in
            let task = Task {
                for await (evento, sessione) in eventi {
                    // All'avvio la sessione salvata può essere scaduta: Supabase la rinnova e
                    // segnala l'esito con un evento successivo, quindi qui non decidiamo nulla.
                    if evento == .initialSession, let sessione, sessione.isExpired { continue }
                    continuazione.yield(sessione.map { Self.utente(da: $0.user) })
                }
                continuazione.finish()
            }
            continuazione.onTermination = { _ in task.cancel() }
        }
    }

    /// Ricava nome, cognome e foto dai metadati del provider (Google li fornisce).
    private static func utente(da user: User) -> UtenteAutenticato {
        let metadati = user.userMetadata
        let completo = metadati["full_name"]?.stringValue ?? metadati["name"]?.stringValue ?? ""
        let parole = completo.split(separator: " ")
        let nome = metadati["given_name"]?.stringValue ?? parole.first.map(String.init) ?? ""
        let cognome = metadati["family_name"]?.stringValue
            ?? parole.dropFirst().joined(separator: " ")
        let avatar = (metadati["avatar_url"]?.stringValue ?? metadati["picture"]?.stringValue)
            .flatMap { URL(string: $0) }
        return UtenteAutenticato(id: user.id, mail: user.email ?? "",
                                 nome: nome, cognome: cognome, avatarURL: avatar)
    }
}
