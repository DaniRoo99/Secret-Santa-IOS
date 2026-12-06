import SwiftUI

struct ContentView: View {
    @State private var archivio: ArchivioGruppiRepository
    @State private var navigazione: Navigazione
    @State private var overlay: GestoreOverlay
    @State private var sessione: SessioneViewModel
    @State private var auth: AuthViewModel
    @State private var gruppiOnline: GruppiOnlineViewModel
    @State private var profilo: ProfiloViewModel
    @State private var esclusioniOnline: EsclusioniOnlineViewModel
    @State private var estrazioneOnline: EstrazioneOnlineViewModel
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
        let mailConfig = AppConfig.corrente.emailJS
        let client = SupabaseClientProvider.creaClient()
        _auth = State(initialValue: AuthViewModel(
            servizio: SupabaseAutenticazioneService(client: client), center: overlay))
        _gruppiOnline = State(initialValue: GruppiOnlineViewModel(
            repository: SupabaseGruppiOnlineRepository(client: client), center: overlay))
        _profilo = State(initialValue: ProfiloViewModel(
            repository: SupabaseProfiloRepository(client: client), center: overlay))
        _esclusioniOnline = State(initialValue: EsclusioniOnlineViewModel(
            repository: SupabaseEsclusioniOnlineRepository(client: client), center: overlay))
        _estrazioneOnline = State(initialValue: EstrazioneOnlineViewModel(
            repository: SupabaseEstrazioniOnlineRepository(client: client),
            invioMail: InvioMailService(sender: EmailJSMailSenderService(configurazione: mailConfig)),
            center: overlay))
        _partecipantiViewModel = State(initialValue: PartecipantiViewModel(
            sessione: sessione, navigazione: navigazione, center: overlay))
        _inviaMailViewModel = State(initialValue: InviaMailViewModel(
            sessione: sessione, navigazione: navigazione, center: overlay,
            invioMail: InvioMailService(sender: EmailJSMailSenderService(configurazione: mailConfig))))
    }

    var body: some View {
        ZStack {
            switch auth.stato {
            case .inCaricamento:
                caricamento
            case .nonAutenticato:
                LoginScreen()
            case .autenticato where !profilo.caricamentoTerminato:
                caricamento
            case .autenticato where profilo.daCompletare:
                // Primo accesso: prima di entrare servono nome, cognome e avatar.
                NavigationStack { ProfiloScreen(obbligatorio: true) }
            case .autenticato:
                NavigationStack(path: $navigazione.path) {
                    HomeScreen()
                        .navigationDestination(for: Route.self) { route in
                            switch route {
                            case .gruppo(let id): GruppoScreen(id: id)
                            case .escludi(let id): EscludiScreen(id: id)
                            case .profilo: ProfiloScreen(obbligatorio: false)
                            case .partecipanti: InserisciPartecipantiScreen(phase: 1)
                            case .esclusioni: InserisciPartecipantiScreen(phase: 2)
                            case .invia: InviaMailScreen()
                            }
                        }
                }
            }
            OverlayHostView()
        }
        .task { await auth.osserva() }
        .task(id: auth.utente?.id) {
            if auth.utente != nil {
                await profilo.carica()
            } else {
                gruppiOnline.svuota()
                profilo.svuota()
                esclusioniOnline.svuota()
                estrazioneOnline.svuota()
            }
        }
        // Salvataggio automatico quando si torna alla schermata iniziale.
        .onChange(of: navigazione.path.isEmpty) { _, vuoto in
            if vuoto { sessione.salvaGruppo() }
        }
        .environment(archivio)
        .environment(navigazione)
        .environment(overlay)
        .environment(sessione)
        .environment(auth)
        .environment(gruppiOnline)
        .environment(profilo)
        .environment(esclusioniOnline)
        .environment(estrazioneOnline)
        .environment(partecipantiViewModel)
        .environment(inviaMailViewModel)
    }

    private var caricamento: some View {
        ProgressView()
            .tint(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Tema.sfondoScaffold.ignoresSafeArea())
    }
}

#Preview {
    ContentView()
}
