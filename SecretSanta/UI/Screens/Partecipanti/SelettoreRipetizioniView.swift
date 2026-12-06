import SwiftUI

/// Scelta di quanto evitare gli abbinamenti degli anni passati (visibile solo se c'è uno storico).
struct SelettoreRipetizioniView: View {
    @Environment(SessioneViewModel.self) private var sessione

    var body: some View {
        @Bindable var sessione = sessione
        HStack {
            Label("evita_ripetizioni", systemImage: "clock.arrow.circlepath")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Tema.rossoIconeTextFields)
            Spacer()
            Picker("evita_ripetizioni", selection: $sessione.politicaRipetizioni) {
                ForEach(PoliticaRipetizioni.allCases) { opzione in
                    Text(opzione.etichetta).tag(opzione)
                }
            }
            .tint(Tema.primario)
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .padding(.vertical, 4)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
        .padding(4)
    }
}

private extension PoliticaRipetizioni {
    var etichetta: LocalizedStringKey {
        switch self {
        case .no: "evita_no"
        case .preferibilmente: "evita_preferibilmente"
        case .forte: "evita_forte"
        }
    }
}
