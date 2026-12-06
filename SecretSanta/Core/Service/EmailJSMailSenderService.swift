import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking   // URLSession su Linux (CI)
#endif

/// Identificativi dell'account EmailJS usato per spedire le mail.
nonisolated struct EmailJSConfig: Sendable {
    let serviceId: String
    let templateId: String
    let userId: String
}

/// Spedisce le mail tramite l'API di EmailJS.
final class EmailJSMailSenderService: MailSenderService {
    private enum Errore: Error {
        case invioDisabilitato
    }

    private let linkInvioMail = "https://api.emailjs.com/api/v1.0/email/send"
    private let configurazione: EmailJSConfig

    init(configurazione: EmailJSConfig) {
        self.configurazione = configurazione
    }

    /// True quando l'app gira sotto test (XCTest / Swift Testing) o in CI: in questi casi
    /// nessuna mail reale deve partire.
    static var invioDisabilitato: Bool {
        let env = ProcessInfo.processInfo.environment
        return env["XCTestConfigurationFilePath"] != nil
            || env["XCTestBundlePath"] != nil
            || env["CI"] != nil
            || env["GITHUB_ACTIONS"] != nil
    }

    func invia(mittente: String, mailMittente: String, destinatario: String) async -> Bool {
        do {
            let statusCode = try await inviaRichiesta(mittenteRegalo: mittente,
                                                       mailMittenteRegalo: mailMittente,
                                                       destinatarioRegalo: destinatario)
            return statusCode == 200
        } catch {
            #if DEBUG
            print("EmailJS errore di rete: \(error)")
            #endif
            return false
        }
    }

    /// Invia la mail tramite EmailJS e restituisce il codice di stato HTTP.
    private func inviaRichiesta(mittenteRegalo: String,
                                mailMittenteRegalo: String,
                                destinatarioRegalo: String) async throws -> Int {
        guard !EmailJSMailSenderService.invioDisabilitato else { throw Errore.invioDisabilitato }
        guard let url = URL(string: linkInvioMail) else { return -1 }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("http://localhost", forHTTPHeaderField: "origin")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "service_id": configurazione.serviceId,
            "template_id": configurazione.templateId,
            "user_id": configurazione.userId,
            "template_params": [
                "mittente_regalo": mittenteRegalo,
                "mail_mittente_regalo": mailMittenteRegalo,
                "destinatario_regalo": destinatarioRegalo
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
        #if DEBUG
        print("EmailJS risposta: \(statusCode) – \(String(data: data, encoding: .utf8) ?? "")")
        #endif
        return statusCode
    }
}
