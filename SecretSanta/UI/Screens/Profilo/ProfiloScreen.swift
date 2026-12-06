import SwiftUI

/// Modifica del profilo. Con `obbligatorio` è la schermata mostrata al primo accesso, finché
/// nome, cognome e avatar non sono stati scelti: non ha il tasto indietro.
struct ProfiloScreen: View {
    @Environment(ProfiloViewModel.self) private var profiloViewModel
    @Environment(Navigazione.self) private var navigazione
    @Environment(GestoreOverlay.self) private var center
    let obbligatorio: Bool

    @State private var nome = ""
    @State private var cognome = ""
    @State private var telefono = ""
    @State private var avatar = AvatarService.nonAssegnato
    @State private var inizializzato = false

    private static let tuttiGliAvatar = AvatarService.nuovaLista()
    private let colonne = [GridItem(.adaptive(minimum: 56), spacing: 10)]

    private var puoSalvare: Bool {
        !nome.trimmingCharacters(in: .whitespaces).isEmpty
            && !cognome.trimmingCharacters(in: .whitespaces).isEmpty
            && avatar != AvatarService.nonAssegnato
            && !profiloViewModel.salvataggioInCorso
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if obbligatorio {
                    Text("profilo_spiegazione")
                        .font(Tema.fontTesto)
                        .foregroundStyle(Tema.bianco)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                campi
                scelta
                Button {
                    Task { await salva() }
                } label: {
                    if profiloViewModel.salvataggioInCorso {
                        ProgressView().tint(.white)
                    } else {
                        Text("salva")
                    }
                }
                .buttonStyle(PulsantePrimarioStyle())
                .disabled(!puoSalvare)
                .padding(.bottom, 24)
            }
            .padding(.top, 16)
            .frame(maxWidth: .infinity)
        }
        .background(Tema.sfondoScaffold.ignoresSafeArea())
        .santaNavBar(title: obbligatorio ? "profilo_titolo" : "profilo")
        .navigationBarBackButtonHidden(obbligatorio)
        .onAppear(perform: inizializza)
    }

    private var campi: some View {
        VStack(spacing: 4) {
            CampoDiTestoView(tipoCampo: "nome", text: $nome, obbligatorio: true)
            CampoDiTestoView(tipoCampo: "cognome", text: $cognome, obbligatorio: true)
            // La mail è quella dell'account Google: serve per recapitare l'abbinamento.
            if let mail = profiloViewModel.profilo?.mail, !mail.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "envelope")
                        .foregroundStyle(Tema.rossoIconeTextFields)
                        .frame(width: 24)
                    Text(mail)
                        .font(.system(size: 16))
                        .foregroundStyle(Tema.grigioSottotitoli)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .frame(width: 300, height: 56)
            }
            // Il telefono è facoltativo: non serve per poter salvare (vedi `puoSalvare`).
            CampoDiTestoView(tipoCampo: "telefono", text: $telefono)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 12)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
    }

    private var scelta: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 4) {
                Text("scegli_avatar")
                Text(verbatim: "*")
            }
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(Tema.rossoIconeTextFields)
            LazyVGrid(columns: colonne, spacing: 10) {
                ForEach(Self.tuttiGliAvatar, id: \.self) { nomeAvatar in
                    Button {
                        avatar = nomeAvatar
                    } label: {
                        Image(nomeAvatar)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 52, height: 52)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Tema.primario,
                                                     lineWidth: avatar == nomeAvatar ? 3 : 0))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 12)
    }

    private func inizializza() {
        guard !inizializzato, let profilo = profiloViewModel.profilo else { return }
        inizializzato = true
        nome = profilo.nome
        cognome = profilo.cognome
        telefono = profilo.telefono
        avatar = profilo.avatar
    }

    private func salva() async {
        let salvato = await profiloViewModel.salva(
            nome: nome, cognome: cognome, telefono: telefono, avatar: avatar)
        guard salvato, !obbligatorio else { return }
        // In modifica si torna indietro; al primo accesso è ContentView a mostrare la home.
        if !navigazione.path.isEmpty { navigazione.path.removeLast() }
        center.showToast(String(localized: "profilo_salvato"))
    }
}
