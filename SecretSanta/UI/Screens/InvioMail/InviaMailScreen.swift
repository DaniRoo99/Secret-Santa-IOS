import SwiftUI

struct InviaMailScreen: View {
    @Environment(InviaMailViewModel.self) private var viewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                LogoAppView()
                    .padding(.top, 80)
                Button("invia_mail") {
                    viewModel.inviaMail()
                }
                .buttonStyle(PulsantePrimarioStyle())
                .padding(.top, 40)
                Button("invia_whatsapp") {}
                    .buttonStyle(PulsantePrimarioStyle())
                    .disabled(true)
                    .padding(.top, 20)
            }
            .frame(maxWidth: .infinity)
        }
        .background(Tema.sfondoScaffold.ignoresSafeArea())
        .santaNavBar(title: "invia")
    }
}
