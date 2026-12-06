import SwiftUI

struct RigaScorrevoleView<Content: View>: View {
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
                    azione(color: Tema.azzurroModifica, icon: "pencil", label: "modifica") {
                        chiudi()
                        onEdit()
                    }
                    azione(color: Tema.rossoIconeTextFields, icon: "trash.fill", label: "elimina") {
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
            .foregroundStyle(Tema.bianco)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(color)
        }
        .buttonStyle(.plain)
    }
}
