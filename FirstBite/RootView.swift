import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var state
    @State private var tab = 0
    @State private var discoverPath = NavigationPath()

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack(path: $discoverPath) {
                DiscoverView(path: $discoverPath).appDestinations()
            }
            .tabItem { Label("Discover", systemImage: "sparkles") }
            .tag(0)

            NavigationStack {
                CookBookView().appDestinations()
            }
            .tabItem { Label("Cook Book", systemImage: "book.closed") }
            .tag(1)

            NavigationStack {
                SavesView().appDestinations()
            }
            .tabItem { Label("Saves", systemImage: "bookmark") }
            .tag(2)
        }
        .tint(Theme.accent)
        .preferredColorScheme(state.appearance.colorScheme)
        .onOpenURL(perform: open)
    }

    /// Handles firstbite://recipe/<id> links from the home screen widget and calendar events.
    private func open(_ url: URL) {
        guard url.scheme == "firstbite", url.host == "recipe",
              let id = url.pathComponents.dropFirst().first,
              let recipe = RecipeData.recipe(id) else { return }
        tab = 0
        discoverPath = NavigationPath([recipe])
    }
}
