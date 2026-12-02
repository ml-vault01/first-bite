import SwiftUI
import MapKit

struct DiscoverView: View {
    @Environment(AppState.self) private var state
    @Binding var path: NavigationPath

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                ScreenHeader(title: "Discover", subtitle: "Tap a pin to explore a region's dishes", showsSearch: true)

                DietFilterBanner()

                WorldMapCard { path.append($0) }
                    .padding(.horizontal, 20)

                startHere
                community
                categories
                everyday
                popularCuisines

                ForEach(Region.withRecipes) { region in
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(title: region.rawValue, seeAll: .region(region))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(RecipeData.cuisines.filter { $0.region == region }) { CuisineTile(cuisine: $0) }
                            }
                            .padding(.horizontal, 20)
                        }
                    }
                }
            }
            .padding(.bottom, 30)
        }
        .screenBackground()
        .toolbar(.hidden, for: .navigationBar)
    }

    private var startHere: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Start here", subtitle: startHereSubtitle, seeAll: .startHere)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(state.starterRecipes.prefix(8)) { DishTile(recipe: $0, size: 130) }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    private var community: some View {
        let recipes = state.visible(CommunityStore.shared.recipes)
        return VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "From the community", subtitle: "Home recipes shared by people like you",
                         seeAll: .community)
            if !recipes.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 14) {
                        ForEach(recipes.prefix(8)) { DishTile(recipe: $0, size: 130) }
                    }
                    .padding(.horizontal, 20)
                }
            }
            ShareRecipeBanner().padding(.horizontal, 20)
        }
    }

    private var startHereSubtitle: String {
        var parts = ["\(state.skill.rawValue)-friendly"]
        if let diet = state.dietSummary { parts.append(diet.lowercased()) }
        if state.maxMinutes > 0 { parts.append("under \(state.maxMinutes) min") }
        if state.budgetFirst { parts.append("cheapest first") }
        return parts.joined(separator: ", ")
    }

    private var categories: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Popular categories", seeAll: .allCategories)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(FoodCategory.allCases) { c in
                        NavigationLink(value: Route.category(c)) {
                            VStack(spacing: 6) {
                                FoodImage(emoji: c.emoji, tint: 0xF2C14E, photo: "photo-\(c.coverRecipeID)", emojiSize: 28)
                                    .frame(width: 64, height: 64)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Theme.mustard, lineWidth: 3))
                                Text(c.rawValue).font(.caption.weight(.medium)).foregroundStyle(Theme.ink)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    private var everyday: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Everyday food", seeAll: .allEveryday)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Everyday.allCases) { e in
                        NavigationLink(value: Route.everyday(e)) {
                            VStack(spacing: 6) {
                                DishArt(emoji: e.emoji, tint: e.tint, photo: "photo-\(e.coverRecipeID)", size: 80, corner: 10)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.ink.opacity(0.25), lineWidth: 1))
                                Text(e.rawValue).font(.caption.weight(.medium)).foregroundStyle(Theme.ink)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    private var popularCuisines: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Popular cuisines", seeAll: .allCuisines)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(["mexican", "indian", "italian", "japanese", "thai", "ethiopian"].map(RecipeData.cuisine)) { c in
                        CuisineTile(cuisine: c, size: 100)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }
}

struct CuisineTile: View {
    let cuisine: Cuisine
    var size: CGFloat = 96

    var body: some View {
        let cover = RecipeData.recipes(in: cuisine).first
        NavigationLink(value: cuisine) {
            VStack(spacing: 6) {
                DishArt(emoji: cover?.emoji ?? cuisine.flag, tint: cuisine.tint, photo: cover?.photo, size: size)
                    .overlay(alignment: .bottomTrailing) {
                        Text(cuisine.flag).font(.system(size: 18))
                            .padding(4)
                            .background(.white, in: Circle())
                            .padding(5)
                    }
                Text(cuisine.name).font(.caption.weight(.semibold)).foregroundStyle(Theme.ink)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(cuisine.name) dishes")
    }
}

/// Interactive world map with a flag pin for every cuisine.
struct WorldMapCard: View {
    var onSelect: (Cuisine) -> Void
    @State private var position: MapCameraPosition = .camera(
        MapCamera(centerCoordinate: CLLocationCoordinate2D(latitude: 20, longitude: 15), distance: 60_000_000))

    var body: some View {
        Map(position: $position) {
            ForEach(RecipeData.cuisines.filter(\.showsOnMap)) { c in
                Annotation(c.name, coordinate: CLLocationCoordinate2D(latitude: c.latitude, longitude: c.longitude)) {
                    Button { onSelect(c) } label: {
                        Text(c.flag)
                            .font(.system(size: 20))
                            .padding(5)
                            .background(Circle().fill(.white))
                            .overlay(Circle().stroke(Theme.accent, lineWidth: 2))
                    }
                    .accessibilityLabel("\(c.name) dishes")
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
        .mapControls { }
        .frame(height: 240)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.divider, lineWidth: 1))
    }
}

struct StartHereView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Simple dishes picked from your cooking preferences. Change them any time in Settings.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
                    .padding(.horizontal, 20)
                if state.starterRecipes.isEmpty {
                    ContentUnavailableView("No matches", systemImage: "fork.knife",
                                           description: Text("Try a longer max cook time in Settings."))
                } else {
                    RecipeGrid(recipes: state.starterRecipes)
                }
            }
            .padding(.vertical)
        }
        .screenBackground()
        .navigationTitle("Start here")
    }
}

struct RecipeListView: View {
    @Environment(AppState.self) private var state
    let title: String
    let emoji: String
    let filter: (Recipe) -> Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                DietFilterBanner()
                RecipeGrid(recipes: state.visible(RecipeData.recipes.filter(filter)))
            }
            .padding(.vertical)
        }
        .screenBackground()
        .navigationTitle("\(emoji) \(title)")
    }
}

// MARK: - See all screens

struct AllCategoriesView: View {
    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(FoodCategory.allCases) { c in
                    CoverCard(title: c.rawValue, subtitle: "\(RecipeData.recipes.filter { $0.categories.contains(c) }.count) dishes",
                              emoji: c.emoji, tint: 0xF2C14E, photo: "photo-\(c.coverRecipeID)", route: .category(c))
                }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Popular categories")
    }
}

struct AllEverydayView: View {
    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(Everyday.allCases) { e in
                    CoverCard(title: e.rawValue, subtitle: "\(RecipeData.recipes.filter { $0.everyday == e }.count) dishes",
                              emoji: e.emoji, tint: e.tint, photo: "photo-\(e.coverRecipeID)", route: .everyday(e))
                }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Everyday food")
    }
}

struct AllCuisinesView: View {
    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ForEach(Region.withRecipes) { region in
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(title: region.rawValue, seeAll: .region(region))
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(RecipeData.cuisines.filter { $0.region == region }) { CuisineTile(cuisine: $0, size: 100) }
                        }
                        .padding(.horizontal, 20)
                    }
                }
            }
            .padding(.vertical)
        }
        .screenBackground()
        .navigationTitle("All cuisines")
    }
}

struct RegionView: View {
    @Environment(AppState.self) private var state
    let region: Region

    var body: some View {
        let cuisines = RecipeData.cuisines.filter { $0.region == region }
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(cuisines) { CuisineTile(cuisine: $0, size: 84) }
                    }
                    .padding(.horizontal, 20)
                }
                SectionTitle(title: "All \(region.rawValue) dishes")
                RecipeGrid(recipes: state.visible(RecipeData.recipes.filter { r in cuisines.contains { $0.id == r.cuisineID } }))
            }
            .padding(.vertical)
        }
        .screenBackground()
        .navigationTitle(region.rawValue)
    }
}

/// Photo card with a title over the bottom, used on the See all screens.
struct CoverCard: View {
    let title: String
    let subtitle: String
    let emoji: String
    let tint: UInt32
    let photo: String
    let route: Route

    var body: some View {
        NavigationLink(value: route) {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay(FoodImage(emoji: emoji, tint: tint, photo: photo))
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.serif(.headline, weight: .semibold))
                        Text(subtitle).font(.caption)
                    }
                    .foregroundStyle(.white)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(LinearGradient(colors: [.black.opacity(0.65), .clear], startPoint: .bottom, endPoint: .top))
                }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}
