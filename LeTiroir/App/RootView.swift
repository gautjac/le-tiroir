import SwiftUI

/// The app shell: a three-tab bar — Personnages (the gallery), Le Tiroir (the drawer of
/// fragments), Réglages — styled for the walnut cabinet. Shows onboarding once on first launch.
struct RootView: View {
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @State private var tab: Tab = .characters

    enum Tab: Hashable { case characters, drawer, settings }

    init() {
        // Tint the tab bar for the walnut cabinet.
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Theme.walnut)
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance

        // Match the nav bars to the cabinet too.
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor(Theme.walnut)
        nav.titleTextAttributes = [.foregroundColor: UIColor(Theme.cream)]
        nav.largeTitleTextAttributes = [.foregroundColor: UIColor(Theme.cream)]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
    }

    var body: some View {
        if hasOnboarded {
            TabView(selection: $tab) {
                CharacterGalleryView()
                    .tag(Tab.characters)
                    .tabItem { Label("Personnages", systemImage: "person.crop.rectangle.stack") }

                TiroirView()
                    .tag(Tab.drawer)
                    .tabItem { Label("Le Tiroir", systemImage: "tray.full") }

                SettingsView()
                    .tag(Tab.settings)
                    .tabItem { Label("Réglages", systemImage: "gearshape") }
            }
            .tint(Theme.brass)
        } else {
            OnboardingView { hasOnboarded = true }
                .transition(.opacity)
        }
    }
}
