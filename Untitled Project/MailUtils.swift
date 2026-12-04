import Foundation

enum MailUtils {
    /// Invia la mail tramite EmailJS e restituisce il codice di stato HTTP.
    static func sendEmail(mittenteRegalo: String,
                          mailMittenteRegalo: String,
                          destinatarioRegalo: String) async throws -> Int {
        let serviceId = "service_uciqnle"
        let templateId = "template_jxwgd1o"
        let userId = "L8H7TyrXfHWQMMRUT"

        guard let url = URL(string: SsGenericConstant.linkInvioMail) else { return -1 }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("http://localhost", forHTTPHeaderField: "origin")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "service_id": serviceId,
            "template_id": templateId,
            "user_id": userId,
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
