import SwiftUI

struct SnackbarView: View {
    @Environment(GestoreOverlay.self) private var center
    let data: GestoreOverlay.SnackData
    private let rossoScuro = Color(red: 92 / 255, green: 11 / 255, blue: 11 / 255)

    var body: some View {
        HStack(spacing: 12) {
            countdown
            Text(LocalizedStringKey(data.contentText))
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(Tema.bianco)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                data.ifUndoExecute()
                center.hideSnackbar()
            } label: {
                Text(LocalizedStringKey(data.buttonLabel))
                    .font(.system(size: 13 * 1.1, weight: .semibold))
                    .foregroundStyle(Tema.bianco)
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
                    .stroke(Tema.bianco, lineWidth: 2)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(rossoScuro, style: StrokeStyle(lineWidth: 2))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(Double(data.second) - elapsed))")
                    .font(.system(size: 17 * 0.85))
                    .foregroundStyle(Tema.bianco)
            }
            .frame(width: 20, height: 20)
        }
        .frame(width: 22)
    }
}
