import SwiftUI

struct HomeScreen: View {
    @Environment(SessioneViewModel.self) private var sessione
    @Environment(Navigazione.self) private var navigazione
    @Environment(ArchivioGruppiRepository.self) private var archivio

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                LogoAppView()
                    .padding(.top, archivio.gruppi.isEmpty ? 170 : 60)
                Button(LocalizedStringKey(archivio.gruppi.isEmpty ? "inizia" : "nuovo_gruppo")) {
                    sessione.ricomincia()
                    navigazione.path.append(.partecipanti)
                }
                .buttonStyle(PulsantePrimarioStyle())
                .padding(.top, archivio.gruppi.isEmpty ? 60 : 40)

                if !archivio.gruppi.isEmpty {
                    ElencoGruppiView()
                        .padding(.top, 32)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 24)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .background(Tema.sfondoScaffold.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}
