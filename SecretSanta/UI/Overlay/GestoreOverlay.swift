import SwiftUI
import Observation

/// Gestisce tutto ciò che nell'app originale compariva sopra le schermate:
/// dialog, flushbar, toast, snackbar con timer e overlay di caricamento.
@Observable
final class GestoreOverlay {
    struct FlushData: Identifiable {
        let id = UUID()
        let title: String
        let message: String
    }

    struct ToastData: Identifiable {
        let id = UUID()
        let message: String
    }

    struct SnackData: Identifiable {
        let id = UUID()
        let contentText: String
        let buttonLabel: String
        let second: Int
        let start = Date()
        let ifUndoExecute: () -> Void
    }

    enum DialogKind {
        /// Aggiunta (`nil`) o modifica di un partecipante: alla conferma il dialog restituisce i dati.
        case inserimento(Partecipante?, conferma: (Partecipante) -> Void)
        case escludi(Partecipante)
    }

    struct DialogData: Identifiable {
        let id = UUID()
        let kind: DialogKind
    }

    var flush: FlushData?
    var toast: ToastData?
    var snack: SnackData?
    var dialog: DialogData?
    var isLoading = false

    // MARK: Dialog

    func showDialog(_ kind: DialogKind) {
        dialog = DialogData(kind: kind)
    }

    func closeDialog() {
        dialog = nil
    }

    // MARK: Flushbar

    func showFlushbar(title: String, message: String) {
        let data = FlushData(title: title, message: message)
        withAnimation(.easeOut(duration: 0.3)) { flush = data }
        Task {
            try? await Task.sleep(for: .milliseconds(1800))
            if flush?.id == data.id {
                withAnimation(.easeIn(duration: 0.3)) { flush = nil }
            }
        }
    }

    // MARK: Toast

    func showToast(_ message: String) {
        let data = ToastData(message: message)
        withAnimation { toast = data }
        Task {
            try? await Task.sleep(for: .milliseconds(3500))
            if toast?.id == data.id {
                withAnimation { toast = nil }
            }
        }
    }

    // MARK: Snackbar con timer (customTimerSnackBar)

    func timerSnackbar(contentText: String,
                       buttonLabel: String = "Undo",
                       second: Int = 4,
                       afterTimeExecute: @escaping () -> Void,
                       ifUndoExecute: @escaping () -> Void) {
        var isExecute = true
        let data = SnackData(contentText: contentText, buttonLabel: buttonLabel, second: second) {
            ifUndoExecute()
            isExecute = false
        }
        withAnimation(.easeOut(duration: 0.25)) { snack = data }

        Task {
            try? await Task.sleep(for: .seconds(second))
            if snack?.id == data.id {
                withAnimation(.easeIn(duration: 0.25)) { snack = nil }
            }
            if isExecute { afterTimeExecute() }
        }
    }

    func hideSnackbar() {
        withAnimation(.easeIn(duration: 0.25)) { snack = nil }
    }
}
