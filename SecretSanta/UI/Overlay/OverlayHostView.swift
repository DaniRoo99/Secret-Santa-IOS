import SwiftUI

struct OverlayHostView: View {
    @Environment(GestoreOverlay.self) private var center

    var body: some View {
        ZStack {
            if let dialog = center.dialog {
                DialogHostView(data: dialog)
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
                    GifAnimataView(name: "loading")
                        .frame(width: 200, height: 125)
                }
                .zIndex(4)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: center.dialog?.id)
    }
}
