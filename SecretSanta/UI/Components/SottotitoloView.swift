import SwiftUI

struct SottotitoloView: View {
    let testo: String
    init(_ testo: String) { self.testo = testo }

    var body: some View {
        Text(testo)
            .font(.system(size: 14, weight: .regular))
            .foregroundStyle(Tema.grigioSottotitoli)
    }
}
