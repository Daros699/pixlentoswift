import SwiftUI

struct RootView: View {
    let model: AppModel
    @State private var logoShownLongEnough = false
    @Environment(\.scenePhase) private var scenePhase

    private var destination: AppDestination {
        logoShownLongEnough ? model.destination : .loading
    }

    var body: some View {
        ZStack {
            switch destination {
            case .loading:
                LogoLoading()
                    .transition(.opacity)
            case .onboarding(let dismissible):
                OnboardingView(
                    onFinish: model.completeOnboarding,
                    onDismiss: dismissible ? model.completeOnboarding : nil
                )
                .transition(.opacity)
            case .codeEntry:
                CodeEntryView(
                    state: model.codeEntryState,
                    onSubmit: model.submitCode,
                    onCodeEdited: model.clearCodeError,
                    onHowItWorks: model.showOnboarding
                )
                .transition(.opacity)
            case .home(let folder):
                HomeView(model: model, folder: folder)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.22), value: destination.key)
        .task {
            guard !logoShownLongEnough else { return }
            try? await Task.sleep(nanoseconds: 800_000_000)
            logoShownLongEnough = true
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.onBecameActive() }
        }
    }
}
