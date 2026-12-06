import Foundation

/// Configurazione dell'app (URL e chiavi dei servizi), letta da `Config.plist` nel bundle.
///
/// È l'equivalente di un `application.yaml`: il file reale (`SecretSanta/Config/Config.plist`) non
/// è nel repository; il modello da copiare e compilare è `Config/Config.example.plist`.
/// I valori finiscono comunque nel pacchetto dell'app e si possono estrarre: qui vanno solo
/// chiavi pensate per essere pubbliche (publishable key, id EmailJS), mai la `secret`/`service_role`.
struct AppConfig {
    let supabaseURL: URL
    let supabasePublishableKey: String
    /// Dove Supabase rimanda l'utente dopo l'accesso con Google. Deve coincidere con uno dei
    /// Redirect URLs configurati in Authentication → URL Configuration.
    let redirectURL: URL
    let emailJS: EmailJSConfig

    /// La configurazione dell'app in esecuzione.
    static let corrente = carica()

    private static func carica() -> AppConfig {
        guard let url = Bundle.main.url(forResource: "Config", withExtension: "plist"),
              let dati = try? Data(contentsOf: url),
              let valori = try? PropertyListSerialization.propertyList(from: dati, format: nil)
                as? [String: String] else {
            preconditionFailure("""
                Config.plist mancante o non valido. Copia Config/Config.example.plist in \
                SecretSanta/Config/Config.plist e compila i valori.
                """)
        }
        func testo(_ chiave: String) -> String {
            guard let valore = valori[chiave], !valore.isEmpty, !valore.hasPrefix("INCOLLA_") else {
                preconditionFailure("Config.plist: il valore di \"\(chiave)\" non è compilato.")
            }
            return valore
        }
        func indirizzo(_ chiave: String) -> URL {
            guard let url = URL(string: testo(chiave)) else {
                preconditionFailure("Config.plist: \"\(chiave)\" non è un URL valido.")
            }
            return url
        }
        return AppConfig(
            supabaseURL: indirizzo("SupabaseURL"),
            supabasePublishableKey: testo("SupabasePublishableKey"),
            redirectURL: indirizzo("AuthRedirectURL"),
            emailJS: EmailJSConfig(serviceId: testo("EmailJSServiceID"),
                                   templateId: testo("EmailJSTemplateID"),
                                   userId: testo("EmailJSUserID")))
    }
}
