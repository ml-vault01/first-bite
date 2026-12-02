import SwiftUI

struct CookBookView: View {
    @Environment(AppState.self) private var state
    @State private var region: Region = .latinAmerican

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ScreenHeader(title: "Cook Book", subtitle: "Every dish, grouped by where it's from")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Region.withRecipes) { r in
                            Button { region = r } label: {
                                Text(r.rawValue)
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .frame(minHeight: 40)
                                    .foregroundStyle(region == r ? .white : Theme.ink)
                                    .background(region == r ? Theme.accent : Theme.card, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(region == r ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal, 20)
                }

                DietFilterBanner()

                ShareRecipeBanner()
                    .padding(.horizontal, 20)

                ForEach(RecipeData.cuisines.filter { $0.region == region }) { cuisine in
                    let dishes = state.visible(RecipeData.recipes(in: cuisine))
                    if !dishes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            NavigationLink(value: cuisine) {
                                HStack {
                                    Text("\(cuisine.flag) \(cuisine.name) Dishes")
                                        .font(.serif(.title2, weight: .semibold))
                                    Image(systemName: "chevron.right").font(.headline)
                                }
                                .foregroundStyle(Theme.ink)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 20)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(alignment: .top, spacing: 12) {
                                    ForEach(dishes) { DishTile(recipe: $0, size: 110) }
                                }
                                .padding(.horizontal, 20)
                            }
                        }
                    }
                }
            }
            .padding(.bottom, 30)
        }
        .screenBackground()
        .toolbar(.hidden, for: .navigationBar)
    }

    private func shortName(_ r: Region) -> String {
        switch r {
        case .latinAmerican: "Latin Am."
        default: r.rawValue
        }
    }
}

struct CuisineView: View {
    @Environment(AppState.self) private var state
    let cuisine: Cuisine

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(cuisine.flag)  \(cuisine.country) · \(cuisine.region.rawValue)")
                        .font(.subheadline.weight(.medium)).foregroundStyle(Theme.muted)
                    Text(cuisine.blurb).font(.body).foregroundStyle(Theme.ink)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(hex: cuisine.tint).opacity(0.35), in: RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal, 20)

                DietFilterBanner()
                let dishes = state.visible(RecipeData.recipes(in: cuisine))
                if dishes.isEmpty {
                    ContentUnavailableView("No dishes match", systemImage: "leaf",
                                           description: Text("None of these fit your dietary needs. You can change them in Settings."))
                } else {
                    RecipeGrid(recipes: dishes)
                }
            }
            .padding(.vertical)
        }
        .screenBackground()
        .navigationTitle("\(cuisine.name) Dishes")
    }
}
