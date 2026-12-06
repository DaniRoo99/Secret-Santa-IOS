import SwiftUI

struct InserisciPartecipantiScreen: View {
    @Environment(GestoreOverlay.self) private var center
    @Environment(PartecipantiViewModel.self) private var viewModel
    let phase: Int

    var body: some View {
        ElencoPartecipantiView(phase: phase)
            .safeAreaInset(edge: .top, spacing: 0) {
                if phase == 2 && viewModel.haStorico {
                    SelettoreRipetizioniView()
                }
            }
            .background(Tema.sfondoScaffold.ignoresSafeArea())
            .overlay(alignment: .bottomTrailing) {
                if viewModel.puoAndareAvanti {
                    PulsanteAvantiView(phase: phase)
                        .padding(16)
                        .padding(.bottom, center.snack != nil ? 56 : 0)
                        .animation(.easeOut(duration: 0.25), value: center.snack?.id)
                }
            }
            .santaNavBar(title: phase == 1 ? "partecipanti" : "escludi_destinatari")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { azione }
            }
    }

    @ViewBuilder
    private var azione: some View {
        if phase == 1 {
            let pieno = viewModel.elencoPieno
            Button {
                viewModel.apriInserimento()
            } label: {
                Image(systemName: "plus")
                    .foregroundStyle(Tema.bianco)
                    .opacity(pieno ? 0 : 1)
            }
            .disabled(pieno)
            .accessibilityLabel(Text("aggiungi"))
        } else if viewModel.haEsclusioni {
            Button {
                viewModel.eliminaTutteLeEsclusioni()
            } label: {
                Image(systemName: "text.badge.xmark")
                    .font(.system(size: 22))
                    .foregroundStyle(Tema.bianco)
            }
            .accessibilityLabel(Text("elimina_tutte_esclusioni"))
        } else {
            Color.clear.frame(width: 48, height: 1)
        }
    }
}
