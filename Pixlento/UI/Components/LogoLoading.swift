import SwiftUI

struct LogoLoading: View {
    var fullScreen = true

    @State private var appeared = false
    @State private var dimmed = false

    var body: some View {
        Image("LogoApp")
            .resizable()
            .scaledToFit()
            .frame(maxWidth: fullScreen ? 235 : 220)
            .opacity((appeared ? 1 : 0) * (dimmed ? 0.8 : 1))
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityLabel("Pixlento")
            .onAppear {
                withAnimation(.easeOut(duration: 0.35)) { appeared = true }
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { dimmed = true }
            }
    }
}
