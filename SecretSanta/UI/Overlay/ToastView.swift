import SwiftUI

struct ToastView: View {
    let data: GestoreOverlay.ToastData

    var body: some View {
        Text(LocalizedStringKey(data.message))
            .font(.system(size: 16))
            .foregroundStyle(Tema.bianco)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Tema.rossoImmagineApp, in: RoundedRectangle(cornerRadius: 25))
            .padding(.horizontal, 24)
    }
}
