# Secret Santa

App iOS in SwiftUI per organizzare il Secret Santa. Si inseriscono i partecipanti, si impostano le esclusioni ("A non può regalare a B"), si estraggono gli abbinamenti e si invia a ciascun partecipante una mail con il nome della persona a cui deve fare il regalo. I gruppi vengono salvati sul dispositivo e le estrazioni passate servono a non ripetere gli stessi abbinamenti negli anni.

## Flusso dell'app

1. **Home** (`HomeScreen`): pulsante "Inizia" / "Nuovo gruppo" ed elenco dei gruppi salvati.
2. **Partecipanti** (`InserisciPartecipantiScreen`, fase 1): aggiunta, modifica (swipe) ed eliminazione (swipe, con "annulla") dei partecipanti, fino a 100.
3. **Esclusioni** (`InserisciPartecipantiScreen`, fase 2): per ogni partecipante si scelgono i destinatari esclusi. Se esiste uno storico compare il selettore "evita ripetizioni". Premendo avanti si calcola l'estrazione.
4. **Invio** (`InviaMailScreen`): invio delle mail; se vanno tutte a buon fine l'estrazione viene registrata nello storico del gruppo e si torna alla Home.

Tornando alla Home, il gruppo corrente viene salvato automaticamente (`ContentView`).

## Architettura

Il progetto usa **MVVM** con un livello `Core` indipendente dalla UI:

```
View (SwiftUI) ──► ViewModel (@Observable) ──► Service / Repository ──► Model
```

- **Model**: tipi di dato puri (struct ed enum, `Codable`/`Sendable`), senza dipendenze da SwiftUI.
- **Service**: logica di business, per lo più `enum` con funzioni statiche senza stato (sorteggio, esclusioni, validazione…). Fa eccezione `InvioMailService`, una classe a cui si inietta il `MailSenderService`.
- **Repository**: stato in memoria dei gruppi salvati e persistenza, dietro il protocollo `GruppiStorageRepository`.
- **ViewModel**: classi `@Observable` che espongono stato e azioni alle View e coordinano servizi, navigazione e overlay.
- **View**: solo presentazione, leggono i ViewModel dall'`Environment`.

**Composizione delle dipendenze**: `ContentView.init()` crea in un unico punto storage, repository, `Navigazione`, `GestoreOverlay` e i ViewModel (iniettando le dipendenze nei costruttori) e li passa alle schermate con `.environment(...)`.

**Core come package**: `Package.swift` espone `SecretSanta/Core` come libreria `SecretSantaCore`, così la logica si può testare con `swift test` anche su Linux (CI). Gli stessi sorgenti sono compilati dall'app iOS. Per questo `Core` non deve importare SwiftUI/UIKit.

## Struttura del repository

```
.
├── Package.swift                  # package SecretSantaCore (solo Core + test)
├── SecretSanta.xcodeproj          # progetto Xcode dell'app
├── SecretSanta/                   # sorgenti dell'app
│   ├── App/
│   ├── Core/
│   │   ├── Model/
│   │   ├── Repository/
│   │   └── Service/
│   ├── Resources/
│   └── UI/
│       ├── Components/
│       ├── Navigation/
│       ├── Overlay/
│       ├── Screens/{Home, Partecipanti, InvioMail}/
│       ├── Theme/
│       └── ViewModels/
├── Tests/SecretSantaCoreTests/    # test del Core (Model, Repository, Service)
└── .github/                       # CI (workflow e project.yml XcodeGen)
```

## Cosa contiene ogni cartella

### `App/`
| File | Contenuto |
|---|---|
| `MyApp.swift` | Entry point `@main`: un `WindowGroup` con `ContentView`. |
| `ContentView.swift` | Radice dell'app: assembla le dipendenze, ospita la `NavigationStack` (mappa `Route` → schermata), l'`OverlayHostView` e il salvataggio automatico al ritorno alla Home. |

### `Core/Model/`
Struct ed enum del dominio.

| Tipo | Descrizione |
|---|---|
| `Partecipante` | Persona (nome, cognome, mail, telefono, avatar) con `id` stabile; `sembraLaStessaPersona(di:)` evita i duplicati (stessa mail o telefono). |
| `Coppia` | Coppia donatore → ricevente identificata dagli `id`; usata per esclusioni e abbinamenti. |
| `Estrazione` | Estrazione confermata (data + coppie), usata solo per lo storico. |
| `GruppoSalvato` | Gruppo persistito: partecipanti, esclusioni, estrazioni, politica ripetizioni, data di modifica. Mantiene il nome storico del campo JSON per leggere i vecchi salvataggi. |
| `PoliticaRipetizioni` | Enum `no` / `preferibilmente` / `forte`: quanto evitare gli abbinamenti del passato. |
| `StatoEsclusione` | Enum `ammesso` / `escluso` / `bloccato` per una coppia. |
| `StatoDestinatario` | Un possibile destinatario con il suo `StatoEsclusione`. |
| `EsitoEsclusione` | Esito di una modifica di esclusione: `applicato` / `bloccato` / `ultimoDestinatario`. |

### `Core/Repository/`
| Tipo | Descrizione |
|---|---|
| `GruppiStorageRepository` | Protocollo (`carica()`, `salva(_:)`) che astrae dove stanno i dati. Contiene anche `MemoriaGruppiStorageRepository`, implementazione in memoria per test e anteprime. |
| `JSONFileGruppiStorageRepository` | Salva i gruppi in `gruppi.json` in Application Support (date ISO 8601, file protetto su iOS). |
| `ArchivioGruppiRepository` | `@Observable`: tiene i gruppi in memoria e li scrive sullo storage a ogni modifica (salva, aggiungi estrazione, rinomina, cancella storico, elimina). Non sa dove vengano scritti. |

### `Core/Service/`
| Tipo | Descrizione |
|---|---|
| `AbbinamentiService` | Sorteggio come assegnamento a costo minimo (algoritmo ungherese, O(n³)). Le esclusioni sono vincoli rigidi; lo storico (`penalitaStorico`, peso dimezzato per ogni estrazione più vecchia) aggiunge solo un costo. |
| `EsclusioniService` | Regole sulle esclusioni: calcolo delle coppie *bloccate* per propagazione, stati dei destinatari, `imposta` (impedisce di lasciare un donatore senza destinatari), `ripulisci`. |
| `AvatarService` | Lista dei 100 avatar (`avatar_1…avatar_100`) e assegnazione casuale. |
| `ValidazioneMailService` | Validazione degli indirizzi mail con regex. |
| `InvioMailService` | Invia le mail in ordine, salta quelle già consegnate e si ferma al primo errore. Definisce il protocollo `MailSenderService`. |
| `EmailJSMailSenderService` | Implementazione di `MailSenderService` tramite l'API di EmailJS. Non invia nulla sotto test o in CI. |

### `Resources/`
`Assets.xcassets` (icona, colore d'accento, logo, avatar), `Localizable.xcstrings` (stringhe localizzate), `loading.gif` (overlay di caricamento).

### `UI/ViewModels/`
| Tipo | Descrizione |
|---|---|
| `SessioneViewModel` | Stato condiviso della sessione: partecipanti, esclusioni, abbinamenti, mail già inviate, gruppo corrente e politica ripetizioni. Carica/salva i gruppi tramite l'archivio e registra le estrazioni. |
| `PartecipantiViewModel` | Logica delle schermate Partecipanti ed Esclusioni: aggiungi/modifica/elimina (con annulla), cambio esclusioni, passaggio alla fase successiva e calcolo dell'estrazione. |
| `InviaMailViewModel` | Logica della schermata di invio: spedisce le mail, mostra errori/conferme e, a invio completato, registra l'estrazione e torna alla Home. |

### `UI/Screens/`
| Cartella | Contenuto |
|---|---|
| `Home/` | `HomeScreen`, `ElencoGruppiView` (elenco gruppi con rinomina, cancella storico, elimina dal menu contestuale). |
| `Partecipanti/` | `InserisciPartecipantiScreen` (fase 1 e 2), `ElencoPartecipantiView`, `InserimentoDialog`, `EscludiDialog`, `PulsanteAvantiView`, `SelettoreRipetizioniView`. |
| `InvioMail/` | `InviaMailScreen`. |

### `UI/Components/`
Componenti riutilizzabili, senza logica di business.

| Tipo | Descrizione |
|---|---|
| `AvatarPartecipanteView`, `LogoAppView`, `GifAnimataView` | Avatar, logo e GIF animata (wrapper `UIViewRepresentable`). |
| `CampoDiTestoView`, `InterruttoreView`, `RigaScorrevoleView` | Campo di testo con etichetta flottante, interruttore custom, riga con swipe per modifica/elimina. |
| `TitoloView`, `SottotitoloView`, `TestoFinaleView` | Testi con stile predefinito. |
| `PulsantePrimarioStyle`, `PulsanteTestoStyle` | `ButtonStyle` dell'app. |
| `SantaNavBarModifier` | `ViewModifier` della barra di navigazione (`.santaNavBar(title:)`). |
| `StringRimuoviEmoji` | Estensione di `String` per togliere le emoji dall'input. |

### `UI/Navigation/`
| Tipo | Descrizione |
|---|---|
| `Route` | Enum delle destinazioni: `partecipanti`, `esclusioni`, `invia`. |
| `Navigazione` | `@Observable` con la pila `path` delle schermate aperte. |

### `UI/Overlay/`
| Tipo | Descrizione |
|---|---|
| `GestoreOverlay` | `@Observable` che gestisce dialog, flushbar, toast, snackbar con timer e overlay di caricamento. |
| `OverlayHostView`, `DialogHostView` | Sovrappongono gli overlay attivi alle schermate. |
| `FlushbarView`, `ToastView`, `SnackbarView` | Viste dei singoli messaggi. |

### `UI/Theme/`
| Tipo | Descrizione |
|---|---|
| `Tema` | Colori e font dell'app. |
| `Configurazione` | Limiti (es. `numMaxPartecipanti = 100`). |
| `TestoRossoModifier`, `TitoloRossoModifier` | Modificatori `.testoRosso()` e `.titoloRosso()`. |

## Test

I test sono in `Tests/SecretSantaCoreTests` (Model, Repository, Service) e coprono solo il `Core`:

```
swift test
```

## CI

`.github/workflows/ci.yml` esegue su push e PR verso `master`/`develop`:

- **Core tests (Linux)**: `swift test` in un container Swift 6.2.
- **iOS build + core tests (macOS)**: `swift test`, poi build per iOS Simulator di un progetto generato con XcodeGen (`.github/ci/project.yml`), perché il `.xcodeproj` nel repository usa un formato che l'Xcode del runner non legge ancora.

In CI (`CI=true`) `EmailJSMailSenderService` non invia mai mail reali.
