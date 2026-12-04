import SwiftUI

struct ListTilePartecipanti: View {
    @Environment(AppState.self) private var appState
    @Environment(OverlayCenter.self) private var center
    let phase: Int

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(appState.partecipanti) { partecipante in
                    SlidableRow(
                        enabled: phase == 1,
                        onEdit: { modifica(partecipante) },
                        onDelete: { elimina(partecipante) }
                    ) {
                        generaListTile(partecipante)
                    }
                    .background(SsGenericConstant.superficie, in: RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
                    .padding(4)
                }
            }
        }
    }

    private func generaListTile(_ partecipante: Partecipante) -> some View {
        let index = appState.partecipanti.firstIndex { $0.id == partecipante.id } ?? 0
        return HStack(spacing: 10) {
            AvatarPartecipante(partecipante: partecipante)
                .frame(width: 44)
            VStack(alignment: .leading, spacing: 2) {
                Titolo("\(partecipante.nome) \(partecipante.cognome)")
                Sottotitolo("\(partecipante.mail) \n\(partecipante.telefono)")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if phase == 1 {
                Trailing("\(index + 1)")
            } else {
                Image(systemName: "person.fill.xmark")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.black.opacity(0.87))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(SsGenericConstant.superficie)
        .contentShape(Rectangle())
        .onTapGesture {
            if phase == 2 {
                center.showDialog(.escludi(partecipante, appState.partecipanti))
            }
        }
    }

    private func modifica(_ partecipante: Partecipante) {
        // Il dialog lavora su una bozza: le modifiche vengono applicate solo se non creano duplicati.
        let bozza = partecipante.copy()
        let originale = (bozza.nome, bozza.cognome, bozza.mail, bozza.telefono)
        center.showDialog(.inserimento(bozza, modifica: true)) {
            guard (bozza.nome, bozza.cognome, bozza.mail, bozza.telefono) != originale else { return }
            let duplicato = appState.partecipanti.contains { $0.id != partecipante.id && $0 == bozza }
            if duplicato {
                center.showFlushbar(title: "attenzione", message: "partecipante_presente")
                return
            }
            partecipante.valorizzaPartecipante(bozza, modifica: true)
            aggiornaDestinatariAmmessi(appState.partecipanti)
        }
    }

    private func elimina(_ partecipante: Partecipante) {
        guard let index = appState.partecipanti.firstIndex(where: { $0.id == partecipante.id }) else { return }
        let partTmp = Partecipante.daUnAltroPartecipante(appState.partecipanti[index])
        let esclusioniPrima = esclusioniUtente(appState.partecipanti)
        appState.partecipanti.remove(at: index)
        aggiornaDestinatariAmmessi(appState.partecipanti)
        let appState = appState
        center.timerSnackbar(
            contentText: "partecipante_eliminato",
            buttonLabel: "annulla",
            second: 5,
            afterTimeExecute: {
                appState.listaAvatar.append(partTmp.avatar)
            },
            ifUndoExecute: {
                appState.partecipanti.insert(partTmp, at: min(index, appState.partecipanti.count))
                aggiornaDestinatariAmmessi(appState.partecipanti)
                // ripristina anche le esclusioni che coinvolgevano il partecipante eliminato
                applicaEsclusioni(esclusioniPrima, a: appState.partecipanti)
            }
        )
    }
}

// MARK: - Riga con azioni a scorrimento (Slidable)

struct SlidableRow<Content: View>: View {
    let enabled: Bool
    let onEdit: () -> Void
    let onDelete: () -> Void
    @ViewBuilder let content: Content

    @State private var offset: CGFloat = 0
    @State private var width: CGFloat = 0
    @State private var rowHeight: CGFloat = 0
    @State private var collapsed = false

    private let extentRatio: CGFloat = 0.6
    private let dismissThreshold: CGFloat = 0.75

    var body: some View {
        ZStack(alignment: .trailing) {
            if enabled && offset < 0 {
                HStack(spacing: 0) {
                    azione(color: SsGenericConstant.azzurroModifica, icon: "pencil", label: "modifica") {
                        chiudi()
                        onEdit()
                    }
                    azione(color: SsGenericConstant.rossoIconeTextFields, icon: "trash.fill", label: "elimina") {
                        elimina()
                    }
                }
                .frame(width: max(-offset, 0))
                .clipped()
            }
            content
                .offset(x: offset)
        }
        .clipShape(RoundedRectangle(cornerRadius: 11))
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
            width = size.width
            if !collapsed { rowHeight = size.height }
        }
        .frame(height: collapsed ? 0 : nil)
        .opacity(collapsed ? 0 : 1)
        .simultaneousGesture(enabled ? drag : nil)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 15)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) || offset != 0 else { return }
                offset = min(0, value.translation.width + (aperto ? -extentRatio * width : 0))
            }
            .onEnded { value in
                let finale = min(0, value.translation.width + (aperto ? -extentRatio * width : 0))
                if -finale > dismissThreshold * width {
                    elimina()
                } else if -finale > extentRatio * width * 0.5 {
                    withAnimation(.easeOut(duration: 0.2)) { offset = -extentRatio * width }
                } else {
                    chiudi()
                }
            }
    }

    private var aperto: Bool { abs(offset + extentRatio * width) < 1 }

    private func chiudi() {
        withAnimation(.easeOut(duration: 0.2)) { offset = 0 }
    }

    private func elimina() {
        withAnimation(.easeOut(duration: 0.2)) { offset = -width }
        Task {
            try? await Task.sleep(for: .milliseconds(200))
            withAnimation(.easeInOut(duration: 0.3)) { collapsed = true }
            try? await Task.sleep(for: .milliseconds(300))
            onDelete()
        }
    }

    private func azione(color: Color, icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 22))
                Text(LocalizedStringKey(label))
                    .font(.system(size: 12))
                    .lineLimit(1)
            }
            .foregroundStyle(SsGenericConstant.bianco)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(color)
        }
        .buttonStyle(.plain)
    }
}
