import SwiftUI

@main
struct PixlentoApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            GlassBackground {
                RootView(model: model)
            }
            .foregroundStyle(Palette.onBackground)
            .tint(Palette.accent)
            .preferredColorScheme(.dark)
            .environment(\.locale, Format.polish)
        }
    }
}
