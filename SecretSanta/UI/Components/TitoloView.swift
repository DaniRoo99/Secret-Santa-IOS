import SwiftUI

struct TitoloView: View {
    let testo: String
    var color: Color?

    init(_ testo: String, color: Color? = nil) {
        self.testo = testo
        self.color = color
    }

    var body: some View {
        Text(testo)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(color ?? Tema.rossoIconeTextFields)
    }
}
