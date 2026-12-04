import SwiftUI

enum SsGenericConstant {
    // INTERI
    static let numMaxPartecipanti = 100

    // STATI
    static let notAssigned = "NOT_ASSIGNED"

    // LINK
    static let linkInvioMail = "https://api.emailjs.com/api/v1.0/email/send"

    // COLORI
    static let rossoIconeTextFields = Color(red: 168 / 255, green: 29 / 255, blue: 29 / 255)
    static let rossoImmagineApp = Color(red: 143 / 255, green: 17 / 255, blue: 17 / 255)
    static let rossoChiaro = Color(red: 245 / 255, green: 67 / 255, blue: 67 / 255)
    static let grigioSottotitoli = Color(red: 87 / 255, green: 86 / 255, blue: 86 / 255)
    static let grigioDisabilitato = Color(red: 129 / 255, green: 129 / 255, blue: 129 / 255)
    static let grigioChiaro = Color(red: 190 / 255, green: 190 / 255, blue: 190 / 255)
    static let azzurroModifica = Color(red: 42 / 255, green: 166 / 255, blue: 245 / 255)
    static let blu = Color(red: 37 / 255, green: 118 / 255, blue: 168 / 255)
    static let bluPulsanteAvanti = Color(red: 3 / 255, green: 61 / 255, blue: 95 / 255)
    static let viola = Color(red: 160 / 255, green: 74 / 255, blue: 217 / 255)
    static let violaScuro = Color(red: 94 / 255, green: 45 / 255, blue: 128 / 255)
    static let verdeChiaro = Color(red: 86 / 255, green: 216 / 255, blue: 120 / 255)
    static let giallo = Color(red: 245 / 255, green: 244 / 255, blue: 164 / 255)
    static let bianco = Color.white

    // Colori del tema (FlexScheme.mandyRed light + Colors.red di Material)
    static let primario = Color(red: 153 / 255, green: 1 / 255, blue: 0)
    static let sfondoScaffold = Color(red: 244 / 255, green: 67 / 255, blue: 54 / 255)
    static let superficie = Color(red: 1, green: 0.98, blue: 0.98)

    // TEXT STYLE
    static let rossoS19W500Font = Font.system(size: 19, weight: .medium)
    static let rossoS15W400Font = Font.system(size: 15, weight: .regular)
}

/// Equivalente di `testoRossoS19W500`.
struct TestoRossoS19W500: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(SsGenericConstant.rossoS19W500Font)
            .foregroundStyle(SsGenericConstant.rossoIconeTextFields)
    }
}

/// Equivalente di `testoRossoS15W400`.
struct TestoRossoS15W400: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(SsGenericConstant.rossoS15W400Font)
            .foregroundStyle(SsGenericConstant.rossoIconeTextFields)
    }
}

extension View {
    func testoRossoS19W500() -> some View { modifier(TestoRossoS19W500()) }
    func testoRossoS15W400() -> some View { modifier(TestoRossoS15W400()) }
}
