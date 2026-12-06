import SwiftUI

struct LogoAppView: View {
    var body: some View {
        ZStack {
            Circle().fill(Color.white)
                .frame(width: 230, height: 230)
            Circle().fill(Tema.rossoImmagineApp)
                .frame(width: 220, height: 220)
            Image("Logo_app")
                .resizable()
                .scaledToFill()
                .frame(width: 200, height: 200)
                .clipShape(Circle())
        }
    }
}
