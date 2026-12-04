import SwiftUI

struct ContentView: View {
    @State private var appState = AppState()
    @State private var overlayCenter = OverlayCenter()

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
        .environment(appState)
        .environment(overlayCenter)
    }
}

struct HomeScreen: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                LogoApp()
                    .padding(.top, 170)
                Button("inizia") {
                    appState.ricomincia()
                    appState.path.append(.partecipanti)
                }
                .buttonStyle(ElevatedButtonStyle())
                .padding(.top, 60)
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
