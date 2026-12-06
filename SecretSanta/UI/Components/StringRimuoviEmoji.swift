import Foundation

extension String {
    /// Equivalente di RemoveEmojiInputFormatter.
    func rimuoviEmoji() -> String {
        var result = String.UnicodeScalarView()
        for scalar in unicodeScalars {
            let props = scalar.properties
            if props.isEmojiPresentation || (props.isEmoji && scalar.value > 0x238C) { continue }
            result.append(scalar)
        }
        return String(result)
    }
}
