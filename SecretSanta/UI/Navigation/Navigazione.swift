import Observation

/// Pila delle schermate aperte: vuota = schermata iniziale.
@Observable
final class Navigazione {
    var path: [Route] = []
}
