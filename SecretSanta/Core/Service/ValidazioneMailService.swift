import Foundation

/// Validazione degli indirizzi email inseriti dall'utente.
enum ValidazioneMailService {
    private static let regex = try! NSRegularExpression(
        pattern: "^[\\p{L}\\p{N}.!#$%&'*+/=?^_`{|}~-]+@[\\p{L}\\p{N}](?:[\\p{L}\\p{N}-]{0,61}[\\p{L}\\p{N}])?(?:\\.[\\p{L}\\p{N}](?:[\\p{L}\\p{N}-]{0,61}[\\p{L}\\p{N}])?)+$")

    static func isValida(_ mail: String) -> Bool {
        let range = NSRange(mail.startIndex..., in: mail)
        return regex.firstMatch(in: mail, range: range) != nil
    }
}
