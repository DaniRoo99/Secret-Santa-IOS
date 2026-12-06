import SwiftUI

struct ContentView: View {
    @State private var archivio: ArchivioGruppiRepository
    @State private var navigazione: Navigazione
    @State private var overlay: GestoreOverlay
    @State private var sessione: SessioneViewModel
    @State private var partecipantiViewModel: PartecipantiViewModel
    @State private var inviaMailViewModel: InviaMailViewModel

    /// Punto in cui si assemblano le dipendenze dell'app: storage, servizi e ViewModel.
    init() {
        let archivio = ArchivioGruppiRepository(storage: JSONFileGruppiStorageRepository())
        let navigazione = Navigazione()
        let overlay = GestoreOverlay()
        let sessione = SessioneViewModel(archivio: archivio)
        _archivio = State(initialValue: archivio)
        _navigazione = State(initialValue: navigazione)
        _overlay = State(initialValue: overlay)
        _sessione = State(initialValue: sessione)
        _partecipantiViewModel = State(initialValue: PartecipantiViewModel(
            sessione: sessione, navigazione: navigazione, center: overlay))
        _inviaMailViewModel = State(initialValue: InviaMailViewModel(
            sessione: sessione, navigazione: navigazione, center: overlay,
            invioMail: InvioMailService(sender: EmailJSMailSenderService())))
    }

    var body: some View {
        ZStack {
            NavigationStack(path: $navigazione.path) {
                HomeScreen()
                    .navigationDestination(for: Route.self) { route in
                        switch route {
                        case .partecipanti: InserisciPartecipantiScreen(phase: 1)
                        case .esclusioni: InserisciPartecipantiScreen(phase: 2)
                        case .invia: InviaMailScreen()
                        }
                    }
            }
            OverlayHostView()
        }
        // Salvataggio automatico quando si torna alla schermata iniziale.
        .onChange(of: navigazione.path.isEmpty) { _, vuoto in
            if vuoto { sessione.salvaGruppo() }
        }
        .environment(archivio)
        .environment(navigazione)
        .environment(overlay)
        .environment(sessione)
        .environment(partecipantiViewModel)
        .environment(inviaMailViewModel)
    }
}

#Preview {
    ContentView()
}
