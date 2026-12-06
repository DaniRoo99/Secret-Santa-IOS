import SwiftUI

struct LoginScreen: View {
    @Environment(AuthViewModel.self) private var auth

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                LogoAppView()
                    .padding(.top, 120)
                Text("login_titolo")
                    .font(Tema.fontTitolo)
                    .foregroundStyle(Tema.bianco)
                    .multilineTextAlignment(.center)
                    .padding(.top, 40)
                    .padding(.horizontal, 32)
                Text("login_sottotitolo")
                    .font(Tema.fontTesto)
                    .foregroundStyle(Tema.bianco.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
                    .padding(.horizontal, 32)
                Button {
                    Task { await auth.accediConGoogle() }
                } label: {
                    if auth.accessoInCorso {
                        ProgressView().tint(.white)
                    } else {
                        Text("login_google")
                    }
                }
                .buttonStyle(PulsantePrimarioStyle())
                .disabled(auth.accessoInCorso)
                .padding(.top, 40)
            }
            .frame(maxWidth: .infinity)
        }
        .background(Tema.sfondoScaffold.ignoresSafeArea())
    }
}
