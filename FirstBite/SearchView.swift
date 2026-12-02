import SwiftUI

struct SearchView: View {
    @Environment(AppState.self) private var state
    @State private var query = ""

    private var results: [Recipe] {
        let all = state.visible(RecipeData.recipes)
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return all }
        return all.filter {
            $0.name.localizedCaseInsensitiveContains(q)
                || $0.cuisine.name.localizedCaseInsensitiveContains(q)
                || $0.cuisine.country.localizedCaseInsensitiveContains(q)
                || $0.ingredients.contains { $0.localizedCaseInsensitiveContains(q) }
        }
    }

    var body: some View {
        List(results) { recipe in
            NavigationLink(value: recipe) {
                HStack(spacing: 12) {
                    DishArt(emoji: recipe.emoji, tint: recipe.cuisine.tint, photo: recipe.photo, size: 52, corner: 10)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(recipe.name).font(.serif(.headline)).foregroundStyle(Theme.ink)
                        Text("\(recipe.cuisine.flag) \(recipe.cuisine.name) · \(recipe.timeLabel)")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }
            .listRowBackground(Theme.background)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .screenBackground()
        .overlay {
            if results.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Dish, country or ingredient")
        .navigationTitle("Search")
    }
}
