import SwiftUI

struct TestoFinaleView: View {
    let testo: String
    init(_ testo: String) { self.testo = testo }

    var body: some View {
        Text(testo)
            .font(.system(size: 13, weight: .regular))
            .foregroundStyle(Tema.grigioSottotitoli)
    }
}
