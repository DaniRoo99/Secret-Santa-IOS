import SwiftUI

struct ContentView: View {
    @State private var appState = AppState()
    @State private var overlayCenter = OverlayCenter()
    @State private var archivio = ArchivioGruppi()

    var body: some View {
        ZStack {
            NavigationStack(path: $appState.path) {
                HomeScreen()
                    .navigationDestination(for: Route.self) { route in
                        switch route {
                        case .partecipanti: InserisciPartecipantiScreen(phase: 1)
                        case .esclusioni: InserisciPartecipantiScreen(phase: 2)
                        case .invia: InviaMailScreen()
                        }
                    }
            }
            OverlayHost()
        }
        // Salvataggio automatico quando si torna alla schermata iniziale.
        .onChange(of: appState.path.isEmpty) { _, vuoto in
            if vuoto { appState.salvaGruppo(in: archivio) }
        }
        .environment(appState)
        .environment(overlayCenter)
        .environment(archivio)
    }
}

struct HomeScreen: View {
    @Environment(AppState.self) private var appState
    @Environment(ArchivioGruppi.self) private var archivio

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                LogoApp()
                    .padding(.top, archivio.gruppi.isEmpty ? 170 : 60)
                Button(LocalizedStringKey(archivio.gruppi.isEmpty ? "inizia" : "nuovo_gruppo")) {
                    appState.ricomincia()
                    appState.path.append(.partecipanti)
                }
                .buttonStyle(ElevatedButtonStyle())
                .padding(.top, archivio.gruppi.isEmpty ? 60 : 40)

                if !archivio.gruppi.isEmpty {
                    ListaGruppi()
                        .padding(.top, 32)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 24)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .background(SsGenericConstant.sfondoScaffold.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct LogoApp: View {
    var body: some View {
        ZStack {
            Circle().fill(Color.white)
                .frame(width: 230, height: 230)
            Circle().fill(SsGenericConstant.rossoImmagineApp)
                .frame(width: 220, height: 220)
            Image("Logo_app")
                .resizable()
                .scaledToFill()
                .frame(width: 200, height: 200)
                .clipShape(Circle())
        }
    }
}

#Preview {
    ContentView()
}
