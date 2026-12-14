import SwiftUI

@main
struct DamlaApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            Group {
                if model.data.onboarded { RootView() } else { OnboardingView() }
            }
            .environment(model)
            .tint(Palette.mid)
            .onChange(of: phase, initial: true) { _, new in
                if new == .active { Task { await model.refresh() } }
            }
        }
    }
}
