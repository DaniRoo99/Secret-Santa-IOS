import SwiftUI

struct DialogHostView: View {
    @Environment(GestoreOverlay.self) private var center
    let data: GestoreOverlay.DialogData

    var body: some View {
        ZStack {
            Color.black.opacity(0.54)
                .ignoresSafeArea()
                .onTapGesture { center.closeDialog() }

            switch data.kind {
            case .inserimento(let partecipante, let conferma):
                InserimentoDialog(partecipante: partecipante, conferma: conferma)
            case .escludi(let partecipante):
                EscludiDialog(partecipante: partecipante)
            }
        }
    }
}
