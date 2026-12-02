import SwiftUI

struct RecipeDetailView: View {
    @Environment(AppState.self) private var state
    @State private var cooking = false
    @State private var confirmDelete = false
    @State private var shopping = false
    @State private var planning = false
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                PhotoGallery(recipe: recipe)

                VStack(alignment: .leading, spacing: 8) {
                    Text(recipe.name).font(.serif(.largeTitle, weight: .semibold)).foregroundStyle(Theme.ink)
                    NavigationLink(value: recipe.cuisine) {
                        Text("\(recipe.cuisine.flag) \(recipe.cuisine.name) · \(recipe.cuisine.region.rawValue)")
                            .font(.subheadline.weight(.medium))
                    }
                    .foregroundStyle(Theme.accent)
                    Text(recipe.summary).font(.body).foregroundStyle(Theme.ink)
                }

                if recipe.isCommunity { CommunityCreditCard(recipe: recipe) }

                facts

                Button { cooking = true } label: {
                    Label("Start cooking", systemImage: "frying.pan.fill")
                        .font(.title3.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 56)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .accessibilityHint("Opens step-by-step cook mode with timers and voice control")

                Button { planning = true } label: {
                    Label("Plan to cook (add to Calendar)", systemImage: "calendar.badge.plus")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.bordered)
                .tint(Theme.accent)

                if !recipe.culture.isEmpty && !recipe.isCommunity {
                    section("About this dish") {
                        Text(recipe.culture).foregroundStyle(Theme.ink)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                    }
                }

                section("Dietary info") { DietInfoCard(recipe: recipe) }

                section("Ingredients") {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(recipe.ingredients, id: \.self) { item in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Circle().fill(Theme.accent).frame(width: 6, height: 6)
                                Text(item).foregroundStyle(Theme.ink)
                            }
                        }
                        Button { shopping = true } label: {
                            Label("Add to shopping list", systemImage: "cart.badge.plus")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 48)
                        }
                        .buttonStyle(.bordered)
                        .tint(Theme.accent)
                        .padding(.top, 8)
                        .accessibilityHint("Sends the ingredients to the Reminders app")
                    }
                }

                section("Directions") {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(Array(recipe.steps.enumerated()), id: \.offset) { i, step in
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(i + 1)")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.ink)
                                    .frame(width: 28, height: 28)
                                    .background(Theme.mustard, in: Circle())
                                    .accessibilityLabel("Step \(i + 1)")
                                Text(step).foregroundStyle(Theme.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }

                Button {
                    state.toggleCooked(recipe)
                } label: {
                    Label(state.isCooked(recipe) ? "You cooked this" : "I cooked this",
                          systemImage: state.isCooked(recipe) ? "checkmark.circle.fill" : "flame")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .tint(state.isCooked(recipe) ? Color(hex: 0x4E7F33) : Theme.accent)

                let related = state.visible(RecipeData.related(to: recipe))
                if !related.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("If you like this, try").font(.serif(.title2, weight: .semibold)).foregroundStyle(Theme.ink)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 12) {
                                ForEach(related) { DishTile(recipe: $0, size: 110) }
                            }
                        }
                        .scrollClipDisabled()
                    }
                }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { state.toggleSave(recipe) } label: {
                    Image(systemName: state.isSaved(recipe) ? "bookmark.fill" : "bookmark")
                }
                .accessibilityLabel(state.isSaved(recipe) ? "Remove from saves" : "Save recipe")
                ShareLink(item: shareText) { Image(systemName: "square.and.arrow.up") }
                    .accessibilityLabel("Share recipe")
                if recipe.isCommunity {
                    Button(role: .destructive) { confirmDelete = true } label: { Image(systemName: "trash") }
                        .accessibilityLabel("Delete this recipe")
                }
            }
        }
        .fullScreenCover(isPresented: $cooking) { CookModeView(recipe: recipe) }
        .sheet(isPresented: $shopping) { AddToShoppingListView(recipe: recipe) }
        .sheet(isPresented: $planning) { PlanMealView(recipe: recipe) }
        .confirmationDialog("Delete \(recipe.name)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete recipe", role: .destructive) {
                if state.isSaved(recipe) { state.toggleSave(recipe) }
                CommunityStore.shared.delete(recipe)
                dismiss()
            }
        } message: {
            Text("This removes the recipe and its photos from this iPhone. You can't undo this.")
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = state.keepScreenOn }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private var facts: some View {
        HStack(spacing: 0) {
            fact("clock", recipe.timeLabel, "Time")
            fact("chart.bar", recipe.difficulty.label, "Level")
            fact("dollarsign.circle", recipe.costLabel, "Cost")
            fact("person.2", "\(recipe.servings)", "Serves")
        }
        .padding(.vertical, 12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
    }

    private func fact(_ symbol: String, _ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).foregroundStyle(Theme.accent)
            Text(value).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.caption2).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.serif(.title2, weight: .semibold)).foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private var shareText: String {
        """
        \(recipe.name) (\(recipe.cuisine.name)) – from First Bite

        Ingredients:
        \(recipe.ingredients.map { "• \($0)" }.joined(separator: "\n"))

        Directions:
        \(recipe.steps.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n"))
        """
    }
}
