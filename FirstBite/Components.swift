import SwiftUI

/// Placeholder food art: a big emoji on the cuisine's color. Swap for real photos later.
struct DishArt: View {
    let emoji: String
    let tint: UInt32
    var photo: String? = nil
    var size: CGFloat = 110
    var corner: CGFloat = 14
    var emojiScale: CGFloat = 0.5

    var body: some View {
        FoodImage(emoji: emoji, tint: tint, photo: photo, emojiSize: size * emojiScale)
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
    }
}

/// Shows the food photo from the asset catalog if there is one, otherwise the emoji on the cuisine's color.
/// Fills whatever frame it is given.
struct FoodImage: View {
    let emoji: String
    let tint: UInt32
    var photo: String? = nil
    var emojiSize: CGFloat = 56

    var body: some View {
        Group {
            if let photo, let image = PhotoLibrary.image(named: photo) {
                Color(hex: tint)
                    .overlay(Image(uiImage: image).resizable().scaledToFill())
                    .clipped()
            } else {
                Color(hex: tint).overlay(Text(emoji).font(.system(size: emojiSize)))
            }
        }
        .accessibilityHidden(true)
    }
}

extension Recipe {
    /// All photos for this dish: the cook's own photos for community recipes,
    /// otherwise photo-<id>, photo-<id>-2, photo-<id>-3 from the asset catalog.
    var photoNames: [String] {
        if !communityPhotos.isEmpty { return communityPhotos }
        let names = ["photo-\(id)", "photo-\(id)-2", "photo-\(id)-3"].filter { PhotoLibrary.image(named: $0) != nil }
        return names.isEmpty ? ["photo-\(id)"] : names
    }

    /// The main photo.
    var photo: String { photoNames[0] }
}

/// Loads photos from the asset catalog, or from community photos saved on this device.
enum PhotoLibrary {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(named name: String) -> UIImage? {
        if let cached = cache.object(forKey: name as NSString) { return cached }
        let image = UIImage(named: name) ?? UIImage(contentsOfFile: CommunityStore.photoURL(for: name).path)
        if let image { cache.setObject(image, forKey: name as NSString) }
        return image
    }
}

/// Swipeable photo gallery with page dots, used at the top of recipe pages.
struct PhotoGallery: View {
    let recipe: Recipe
    var height: CGFloat = 260
    @State private var page = 0

    var body: some View {
        let names = recipe.photoNames
        TabView(selection: $page) {
            ForEach(Array(names.enumerated()), id: \.offset) { i, name in
                FoodImage(emoji: recipe.emoji, tint: recipe.cuisine.tint, photo: name, emojiSize: 110)
                    .tag(i)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: names.count > 1 ? .always : .never))
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(alignment: .topTrailing) {
            if names.count > 1 {
                Text("\(page + 1) / \(names.count)")
                    .font(.caption.weight(.semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.black.opacity(0.5), in: Capsule())
                    .padding(10)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Photo \(page + 1) of \(names.count) of \(recipe.name)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: page = min(page + 1, names.count - 1)
            case .decrement: page = max(page - 1, 0)
            @unknown default: break
            }
        }
    }
}

struct SectionTitle: View {
    let title: String
    var subtitle: String? = nil
    /// When set, shows a "See all" link on the right that opens this route.
    var seeAll: Route? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.serif(.title3, weight: .semibold)).foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle).font(.footnote).foregroundStyle(Theme.muted)
                }
            }
            Spacer()
            if let seeAll {
                NavigationLink(value: seeAll) {
                    Text("See all")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(minHeight: 44)
                }
                .accessibilityLabel("See all \(title)")
            }
        }
        .padding(.horizontal, 20)
    }
}

/// Large serif page title with the search and settings buttons, matching the hi-fi layout.
struct ScreenHeader: View {
    let title: String
    var subtitle: String? = nil
    var showsSearch = false

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.serif(.largeTitle, weight: .semibold)).foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle).font(.subheadline).foregroundStyle(Theme.muted)
                }
            }
            Spacer()
            HStack(spacing: 6) {
                if showsSearch {
                    NavigationLink(value: Route.search) {
                        Image(systemName: "magnifyingglass").font(.title2.weight(.semibold))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Search recipes")
                }
                NavigationLink(value: Route.settings) {
                    AvatarView(size: 40)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Profile and settings")
            }
            .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
}

/// Square dish tile used in horizontal rows.
struct DishTile: View {
    let recipe: Recipe
    var size: CGFloat = 120

    var body: some View {
        NavigationLink(value: recipe) {
            VStack(alignment: .leading, spacing: 6) {
                DishArt(emoji: recipe.emoji, tint: recipe.cuisine.tint, photo: recipe.photo, size: size)
                Text(recipe.name).font(.serif(.subheadline, weight: .semibold))
                    .foregroundStyle(Theme.ink).lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                Text("\(recipe.timeLabel) · \(recipe.costLabel)")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            .frame(width: size)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("\(recipe.cuisine.name), \(recipe.difficulty.label)")
    }
}

/// Card used in two-column grids.
struct RecipeCard: View {
    let recipe: Recipe

    var body: some View {
        NavigationLink(value: recipe) {
            VStack(alignment: .leading, spacing: 8) {
                Color.clear
                    .aspectRatio(1.15, contentMode: .fit)
                    .overlay(FoodImage(emoji: recipe.emoji, tint: recipe.cuisine.tint, photo: recipe.photo))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                Text(recipe.name).font(.serif(.headline)).foregroundStyle(Theme.ink)
                    .lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                HStack(spacing: 8) {
                    Label(recipe.timeLabel, systemImage: "clock")
                    Text(recipe.costLabel)
                }
                .font(.caption).foregroundStyle(Theme.muted)
            }
            .padding(10)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

struct RecipeGrid: View {
    let recipes: [Recipe]
    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 14) {
            ForEach(recipes) { RecipeCard(recipe: $0) }
        }
        .padding(.horizontal, 20)
    }
}

/// Shared navigation destinations for every tab.
struct AppDestinations: ViewModifier {
    func body(content: Content) -> some View {
        content
            .navigationDestination(for: Recipe.self) { RecipeDetailView(recipe: $0) }
            .navigationDestination(for: Cuisine.self) { CuisineView(cuisine: $0) }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .settings: SettingsView()
                case .search: SearchView()
                case .category(let c): RecipeListView(title: c.rawValue, emoji: c.emoji, filter: { $0.categories.contains(c) })
                case .everyday(let e): RecipeListView(title: e.rawValue, emoji: e.emoji, filter: { $0.everyday == e })
                case .startHere: StartHereView()
                case .allCategories: AllCategoriesView()
                case .allEveryday: AllEverydayView()
                case .allCuisines: AllCuisinesView()
                case .region(let r): RegionView(region: r)
                case .community: CommunityView()
                case .dietary: DietaryNeedsView()
                }
            }
    }
}

extension View {
    func appDestinations() -> some View { modifier(AppDestinations()) }

    func screenBackground() -> some View {
        background(Theme.background.ignoresSafeArea())
    }
}

/// The person's profile photo, or their initials on a colored circle when they haven't added one.
struct AvatarView: View {
    @Environment(AppState.self) private var state
    var size: CGFloat = 40

    var body: some View {
        Group {
            if let image = state.avatar {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Theme.mustard.overlay(
                    Text(state.initials)
                        .font(.system(size: size * 0.4, weight: .bold, design: .serif))
                        .foregroundStyle(Color(hex: 0x2B2418))
                        .minimumScaleFactor(0.6))
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Theme.ink.opacity(0.15), lineWidth: 1))
        .accessibilityHidden(true)
    }
}

/// Shows which dietary needs are hiding dishes, so a short list never looks like a bug.
struct DietFilterBanner: View {
    @Environment(AppState.self) private var state

    var body: some View {
        if let summary = state.dietSummary {
            NavigationLink(value: Route.dietary) {
                HStack(spacing: 10) {
                    Image(systemName: "line.3.horizontal.decrease.circle.fill").foregroundStyle(Theme.accent)
                    Text("Showing \(summary.lowercased()) dishes")
                        .font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                    Text("Change").font(.footnote.weight(.bold)).foregroundStyle(Theme.accent)
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .frame(minHeight: 44)
                .background(Theme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .accessibilityHint("Opens dietary needs")
        }
    }
}

/// Lays out small tags in rows that wrap.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(in: proposal.width ?? 300, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(in: bounds.width, subviews: subviews)
        for (i, frame) in result.frames.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                              proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(in width: CGFloat, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        var frames: [CGRect] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            maxX = max(maxX, x - spacing)
        }
        return (CGSize(width: maxX, height: y + rowHeight), frames)
    }
}

/// "Contains" and "Fits" tags for a recipe, worked out from its ingredients.
struct DietInfoCard: View {
    @Environment(AppState.self) private var state
    let recipe: Recipe

    var body: some View {
        let contains = recipe.flags.labels
        let fits = recipe.suitableDiets
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Contains").font(.caption.weight(.bold)).foregroundStyle(Theme.muted)
                if contains.isEmpty {
                    Text("None of the common allergens or meats").font(.subheadline).foregroundStyle(Theme.ink)
                } else {
                    FlowLayout {
                        ForEach(contains, id: \.self) { tag($0, warm: true) }
                    }
                }
            }
            if !fits.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Fits").font(.caption.weight(.bold)).foregroundStyle(Theme.muted)
                    FlowLayout {
                        ForEach(fits) { tag($0.rawValue, warm: false) }
                    }
                }
            }
            ForEach(recipe.sourcingNotes(for: state.diets), id: \.self) { note in
                Label(note, systemImage: "checkmark.seal")
                    .font(.footnote.weight(.medium)).foregroundStyle(Theme.ink)
            }
            Text("Based on the ingredient list. Check labels if you have an allergy.")
                .font(.caption2).foregroundStyle(Theme.muted)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    private func tag(_ text: String, warm: Bool) -> some View {
        Text(text.prefix(1).uppercased() + text.dropFirst())
            .font(.footnote.weight(.semibold))
            .padding(.horizontal, 10).padding(.vertical, 5)
            .foregroundStyle(warm ? Theme.accent : Color(hex: 0x4E7F33))
            .background((warm ? Theme.accent : Color(hex: 0x4E7F33)).opacity(0.15), in: Capsule())
    }
}
