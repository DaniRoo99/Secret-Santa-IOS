import SwiftUI
import UIKit
import ImageIO

// MARK: - GIF animata

struct GifView: UIViewRepresentable {
    let name: String

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = .scaleAspectFit
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        view.image = GifView.animatedImage(named: name)
        return view
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {}

    private static func animatedImage(named name: String) -> UIImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "gif"),
              let data = try? Data(contentsOf: url),
              let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        var frames: [UIImage] = []
        var duration = 0.0
        for index in 0..<CGImageSourceGetCount(source) {
            guard let cgImage = CGImageSourceCreateImageAtIndex(source, index, nil) else { continue }
            frames.append(UIImage(cgImage: cgImage))
            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
            let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            let delay = (gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                ?? (gif?[kCGImagePropertyGIFDelayTime] as? Double) ?? 0.1
            duration += delay > 0.011 ? delay : 0.1
        }
        return UIImage.animatedImage(with: frames, duration: duration)
    }
}

// MARK: - Pulsante (ElevatedButton del tema)

struct ElevatedButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(isEnabled ? Color.white : Color.black.opacity(0.38))
            .padding(.horizontal, 24)
            .frame(minWidth: 64, minHeight: 40)
            .background(
                Capsule().fill(isEnabled ? SsGenericConstant.primario : Color.black.opacity(0.12))
            )
            .overlay(Capsule().fill(Color.white.opacity(configuration.isPressed ? 0.12 : 0)))
            .shadow(color: .black.opacity(isEnabled ? 0.25 : 0), radius: 2, y: 1)
    }
}

// MARK: - Switch (stile Material 3 con colori personalizzati)

struct MaterialSwitch: View {
    let isOn: Bool
    let blocked: Bool
    let onChanged: (Bool) -> Void

    private let rossoGrigio = Color(red: 150 / 255, green: 150 / 255, blue: 150 / 255)
    private let grigioScuro = Color(red: 94 / 255, green: 93 / 255, blue: 93 / 255)
    private let grigioBloccato = Color(red: 129 / 255, green: 129 / 255, blue: 129 / 255)
    private let outline = Color(red: 121 / 255, green: 116 / 255, blue: 126 / 255)

    var body: some View {
        let trackColor: Color = isOn
            ? (blocked ? rossoGrigio : SsGenericConstant.primario)
            : (blocked ? rossoGrigio : grigioScuro)
        let thumbColor: Color = isOn
            ? (blocked ? grigioBloccato : .white)
            : (blocked ? grigioBloccato : outline)

        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(trackColor)
                .overlay(Capsule().stroke(isOn ? Color.clear : outline, lineWidth: 2))
            Circle()
                .fill(thumbColor)
                .frame(width: isOn ? 24 : 16, height: isOn ? 24 : 16)
                .padding(.horizontal, isOn ? 4 : 8)
        }
        .frame(width: 52, height: 32)
        .contentShape(Capsule())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) { onChanged(!isOn) }
        }
    }
}

// MARK: - Campo di testo (InputDecoration con underline e label animata)

struct CampoDiTesto: View {
    let tipoCampo: String
    @Binding var text: String
    @FocusState private var focused: Bool

    private var mailNonValida: Bool {
        !text.isEmpty && tipoCampo == "mail" && !EmailValidator.validate(text)
    }

    private var floating: Bool { focused || !text.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ZStack(alignment: .leading) {
                HStack(spacing: 12) {
                    icona
                        .frame(width: 24)
                    ZStack(alignment: .leading) {
                        Text(LocalizedStringKey(tipoCampo))
                            .font(.system(size: floating ? 12 : 16))
                            .foregroundStyle(floating ? SsGenericConstant.rossoIconeTextFields : Color(red: 129 / 255, green: 129 / 255, blue: 129 / 255))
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
                                    : newValue.removingEmoji()
                                if filtrato != newValue { text = filtrato }
                            }
                    }
                }
                .padding(.horizontal, 12)
                .frame(height: 56)
            }
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(mailNonValida ? Color.red : SsGenericConstant.rossoIconeTextFields)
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
        let rosso = SsGenericConstant.rossoIconeTextFields
        switch tipoCampo {
        case "nome": Image(systemName: "person").foregroundStyle(rosso)
        case "cognome": Image(systemName: "person.fill").foregroundStyle(rosso)
        case "mail": Image(systemName: "envelope").foregroundStyle(rosso)
        case "telefono": Image(systemName: "phone.fill").foregroundStyle(rosso)
        default: Image(systemName: "info.circle").foregroundStyle(rosso)
        }
    }
}

extension String {
    /// Equivalente di RemoveEmojiInputFormatter.
    func removingEmoji() -> String {
        var result = String.UnicodeScalarView()
        for scalar in unicodeScalars {
            let props = scalar.properties
            if props.isEmojiPresentation || (props.isEmoji && scalar.value > 0x238C) { continue }
            result.append(scalar)
        }
        return String(result)
    }
}

// MARK: - Validazione mail (email_validator)

enum EmailValidator {
    private static let regex = try! NSRegularExpression(
        pattern: "^[\\p{L}\\p{N}.!#$%&'*+/=?^_`{|}~-]+@[\\p{L}\\p{N}](?:[\\p{L}\\p{N}-]{0,61}[\\p{L}\\p{N}])?(?:\\.[\\p{L}\\p{N}](?:[\\p{L}\\p{N}-]{0,61}[\\p{L}\\p{N}])?)+$")

    static func validate(_ mail: String) -> Bool {
        let range = NSRange(mail.startIndex..., in: mail)
        return regex.firstMatch(in: mail, range: range) != nil
    }
}

// MARK: - Testi e avatar

struct Titolo: View {
    let testo: String
    var color: Color?

    init(_ testo: String, color: Color? = nil) {
        self.testo = testo
        self.color = color
    }

    var body: some View {
        Text(testo)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(color ?? SsGenericConstant.rossoIconeTextFields)
    }
}

struct Sottotitolo: View {
    let testo: String
    init(_ testo: String) { self.testo = testo }

    var body: some View {
        Text(testo)
            .font(.system(size: 14, weight: .regular))
            .foregroundStyle(SsGenericConstant.grigioSottotitoli)
    }
}

struct Trailing: View {
    let testo: String
    init(_ testo: String) { self.testo = testo }

    var body: some View {
        Text(testo)
            .font(.system(size: 13, weight: .regular))
            .foregroundStyle(SsGenericConstant.grigioSottotitoli)
    }
}

struct AvatarPartecipante: View {
    let partecipante: Partecipante
    var disabled: Bool?

    var body: some View {
        if partecipante.avatar == SsGenericConstant.notAssigned {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
        } else {
            ZStack {
                Circle().fill(SsGenericConstant.rossoIconeTextFields)
                    .frame(width: 44, height: 44)
                Circle().fill(Color.white)
                    .frame(width: 40, height: 40)
                Image(partecipante.avatar)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())
                if disabled == true {
                    Circle()
                        .fill(Color.gray.opacity(0.5))
                        .frame(width: 40, height: 40)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }
            .frame(width: 44, height: 44)
        }
    }
}
