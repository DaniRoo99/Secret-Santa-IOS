import SwiftUI
import Observation

/// Gestisce tutto ciò che nell'app originale compariva sopra le schermate:
/// dialog, flushbar, toast, snackbar con timer e overlay di caricamento.
@Observable
final class OverlayCenter {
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
        case inserimento(Partecipante, modifica: Bool)
        case escludi(Partecipante, [Partecipante])
    }

    struct DialogData: Identifiable {
        let id = UUID()
        let kind: DialogKind
        let onDismiss: () -> Void
    }

    var flush: FlushData?
    var toast: ToastData?
    var snack: SnackData?
    var dialog: DialogData?
    var isLoading = false

    // MARK: Dialog

    func showDialog(_ kind: DialogKind, onDismiss: @escaping () -> Void = {}) {
        dialog = DialogData(kind: kind, onDismiss: onDismiss)
    }

    func closeDialog() {
        guard let current = dialog else { return }
        dialog = nil
        current.onDismiss()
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

// MARK: - Host

struct OverlayHost: View {
    @Environment(OverlayCenter.self) private var center

    var body: some View {
        ZStack {
            if let dialog = center.dialog {
                DialogHost(data: dialog)
                    .transition(.opacity)
                    .zIndex(1)
            }

            VStack {
                if let flush = center.flush {
                    FlushbarView(data: flush)
                        .transition(.move(edge: .top))
                }
                Spacer()
            }
            .zIndex(2)

            VStack {
                if let toast = center.toast {
                    ToastView(data: toast)
                        .padding(.top, 60)
                        .transition(.opacity)
                }
                Spacer()
            }
            .zIndex(3)

            VStack {
                Spacer()
                if let snack = center.snack {
                    SnackbarView(data: snack)
                        .id(snack.id)
                        .transition(.move(edge: .bottom))
                }
            }
            .zIndex(1)

            if center.isLoading {
                ZStack {
                    Color.black.opacity(0.4).ignoresSafeArea()
                    GifView(name: "loading")
                        .frame(width: 200, height: 125)
                }
                .zIndex(4)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: center.dialog?.id)
    }
}

// MARK: - Dialog

private struct DialogHost: View {
    @Environment(OverlayCenter.self) private var center
    let data: OverlayCenter.DialogData

    var body: some View {
        ZStack {
            Color.black.opacity(0.54)
                .ignoresSafeArea()
                .onTapGesture { center.closeDialog() }

            switch data.kind {
            case .inserimento(let partecipante, let modifica):
                DialogInserimento(partecipante: partecipante, modifica: modifica)
            case .escludi(let partecipante, let list):
                DialogEscludi(partecipante: partecipante, list: list)
            }
        }
    }
}

// MARK: - Flushbar

private struct FlushbarView: View {
    let data: OverlayCenter.FlushData

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "xmark.octagon.fill")
                .font(.system(size: 30))
                .foregroundStyle(SsGenericConstant.rossoIconeTextFields)
            VStack(alignment: .leading, spacing: 4) {
                Text(LocalizedStringKey(data.title)).testoRossoS19W500()
                Text(LocalizedStringKey(data.message)).testoRossoS15W400()
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SsGenericConstant.bianco.ignoresSafeArea(edges: .top))
        .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
    }
}

// MARK: - Toast

private struct ToastView: View {
    let data: OverlayCenter.ToastData

    var body: some View {
        Text(LocalizedStringKey(data.message))
            .font(.system(size: 16))
            .foregroundStyle(SsGenericConstant.bianco)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(SsGenericConstant.rossoImmagineApp, in: RoundedRectangle(cornerRadius: 25))
            .padding(.horizontal, 24)
    }
}

// MARK: - Snackbar

private struct SnackbarView: View {
    @Environment(OverlayCenter.self) private var center
    let data: OverlayCenter.SnackData
    private let rossoScuro = Color(red: 92 / 255, green: 11 / 255, blue: 11 / 255)

    var body: some View {
        HStack(spacing: 12) {
            countdown
            Text(LocalizedStringKey(data.contentText))
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(SsGenericConstant.bianco)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                data.ifUndoExecute()
                center.hideSnackbar()
            } label: {
                Text(LocalizedStringKey(data.buttonLabel))
                    .font(.system(size: 13 * 1.1, weight: .semibold))
                    .foregroundStyle(SsGenericConstant.bianco)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(red: 168 / 255, green: 29 / 255, blue: 29 / 255).opacity(234 / 255),
                    in: RoundedRectangle(cornerRadius: 4))
        .padding(6)
        .contentShape(Rectangle())
        .onTapGesture { center.hideSnackbar() }
    }

    private var countdown: some View {
        TimelineView(.animation) { context in
            let elapsed = min(max(context.date.timeIntervalSince(data.start), 0), Double(data.second))
            let progress = elapsed / Double(data.second)
            ZStack {
                Circle()
                    .stroke(SsGenericConstant.bianco, lineWidth: 2)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(rossoScuro, style: StrokeStyle(lineWidth: 2))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(Double(data.second) - elapsed))")
                    .font(.system(size: 17 * 0.85))
                    .foregroundStyle(SsGenericConstant.bianco)
            }
            .frame(width: 20, height: 20)
        }
        .frame(width: 22)
    }
}
