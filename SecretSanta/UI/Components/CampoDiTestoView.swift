import SwiftUI

struct CampoDiTestoView: View {
    let tipoCampo: String
    @Binding var text: String
    /// Aggiunge un asterisco all'etichetta.
    var obbligatorio = false
    @FocusState private var focused: Bool

    private var etichetta: String {
        let testo = Bundle.main.localizedString(forKey: tipoCampo, value: nil, table: nil)
        return obbligatorio ? testo + " *" : testo
    }

    private var mailNonValida: Bool {
        !text.isEmpty && tipoCampo == "mail" && !ValidazioneMailService.isValida(text)
    }

    private var floating: Bool { focused || !text.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ZStack(alignment: .leading) {
                HStack(spacing: 12) {
                    icona
                        .frame(width: 24)
                    ZStack(alignment: .leading) {
                        Text(verbatim: etichetta)
                            .font(.system(size: floating ? 12 : 16))
                            .foregroundStyle(floating ? Tema.rossoIconeTextFields : Color(red: 129 / 255, green: 129 / 255, blue: 129 / 255))
                            .offset(y: floating ? -18 : 0)
                            .animation(.easeOut(duration: 0.15), value: floating)
                        TextField("", text: $text)
                            .focused($focused)
                            .font(.system(size: 16))
                            .keyboardType(tipoCampo == "telefono" ? .phonePad : .emailAddress)
                            .textInputAutocapitalization(.never)
                            .padding(.top, 14)
                            .onChange(of: text) { _, newValue in
                                let filtrato = tipoCampo == "telefono"
                                    ? String(newValue.filter { $0.isASCII && $0.isNumber }.prefix(10))
                                    : newValue.rimuoviEmoji()
                                if filtrato != newValue { text = filtrato }
                            }
                    }
                }
                .padding(.horizontal, 12)
                .frame(height: 56)
            }
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(mailNonValida ? Color.red : Tema.rossoIconeTextFields)
                    .frame(height: focused ? 2 : 1)
            }
            if mailNonValida {
                Text("mail_non_valida")
                    .font(.system(size: 12))
                    .foregroundStyle(Color(red: 179 / 255, green: 38 / 255, blue: 30 / 255))
                    .padding(.horizontal, 12)
            }
        }
        .frame(width: 300)
    }

    @ViewBuilder
    private var icona: some View {
        let rosso = Tema.rossoIconeTextFields
        switch tipoCampo {
        case "nome": Image(systemName: "person").foregroundStyle(rosso)
        case "cognome": Image(systemName: "person.fill").foregroundStyle(rosso)
        case "mail": Image(systemName: "envelope").foregroundStyle(rosso)
        case "telefono": Image(systemName: "phone.fill").foregroundStyle(rosso)
        default: Image(systemName: "info.circle").foregroundStyle(rosso)
        }
    }
}
