import SwiftUI
import SwiftData

@main
struct LeTiroirApp: App {
    private let container = TiroirStore.makeContainer()

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)   // the cabinet lives in a quiet, low-lit room
                .tint(Theme.brass)
        }
        .modelContainer(container)
    }
}
