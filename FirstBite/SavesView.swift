import SwiftUI

struct SavesView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScreenHeader(title: "Saved Recipes")
            if state.savedRecipes.isEmpty {
                ContentUnavailableView {
                    Label("Save recipes to cook later", systemImage: "bookmark")
                } description: {
                    Text("Tap the bookmark on any recipe and it shows up here.")
                }
                .frame(maxHeight: .infinity)
            } else {
                List {
                    ForEach(state.savedRecipes) { recipe in
                        NavigationLink(value: recipe) {
                            HStack(spacing: 14) {
                                DishArt(emoji: recipe.emoji, tint: recipe.cuisine.tint, photo: recipe.photo, size: 76, corner: 12)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(recipe.name).font(.serif(.headline)).foregroundStyle(Theme.ink)
                                    Text(recipe.cuisine.name).font(.caption.italic()).foregroundStyle(Theme.muted)
                                    Text("~ \(recipe.timeLabel)").font(.caption.italic()).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                        .listRowBackground(Theme.background)
                        .listRowSeparatorTint(Theme.divider)
                        .swipeActions {
                            Button(role: .destructive) { state.toggleSave(recipe) } label: {
                                Label("Remove", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .screenBackground()
        .toolbar(.hidden, for: .navigationBar)
    }
}
