import Foundation

enum Region: String, CaseIterable, Identifiable, Hashable, Codable {
    case latinAmerican = "Latin American"
    case asian = "Asian"
    case european = "European"
    case african = "African"
    case northAmerican = "North American"
    case middleEastern = "Middle Eastern"
    case oceanian = "Oceanian"
    var id: String { rawValue }

    /// Regions that have at least one dish, in display order.
    static var withRecipes: [Region] {
        let used = Set(RecipeData.recipes.map { $0.cuisine.region })
        return allCases.filter(used.contains)
    }
}

struct Cuisine: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let country: String
    let region: Region
    let flag: String
    let tint: UInt32
    let latitude: Double
    let longitude: Double
    let blurb: String
    /// False for community countries we couldn't place on the map.
    var showsOnMap = true
}

enum FoodCategory: String, CaseIterable, Identifiable, Hashable, Codable {
    case comfort = "Comfort Food"
    case seafood = "Seafood"
    case chicken = "Chicken"
    case beef = "Beef"
    case veggie = "Veggie"
    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .comfort: "🍲"
        case .seafood: "🦐"
        case .chicken: "🍗"
        case .beef: "🥩"
        case .veggie: "🥦"
        }
    }

    /// Recipe whose photo represents this category.
    var coverRecipeID: String {
        switch self {
        case .comfort: "chana-masala"
        case .seafood: "pad-thai"
        case .chicken: "enchiladas"
        case .beef: "tacos"
        case .veggie: "greek-salad"
        }
    }
}

enum Everyday: String, CaseIterable, Identifiable, Hashable, Codable {
    case soup = "Soup"
    case handheld = "Handhelds"
    case rice = "Rice Bowls"
    case pasta = "Pasta"
    case sides = "Snacks & Sides"
    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .soup: "🥣"
        case .handheld: "🌯"
        case .rice: "🍚"
        case .pasta: "🍝"
        case .sides: "🥑"
        }
    }

    var tint: UInt32 {
        switch self {
        case .soup: 0xF4C7B8
        case .handheld: 0xC9DDF2
        case .rice: 0xF6E3A1
        case .pasta: 0xF7D2A0
        case .sides: 0xCFE5B8
        }
    }

    /// Recipe whose photo represents this group.
    var coverRecipeID: String {
        switch self {
        case .soup: "pho"
        case .handheld: "burritos"
        case .rice: "fried-rice"
        case .pasta: "aglio-olio"
        case .sides: "guacamole"
        }
    }
}

enum Difficulty: Int, CaseIterable, Comparable, Codable {
    case beginner = 1, intermediate = 2
    static func < (a: Difficulty, b: Difficulty) -> Bool { a.rawValue < b.rawValue }
    var label: String { self == .beginner ? "Beginner" : "Intermediate" }
}

struct Recipe: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let cuisineID: String
    let emoji: String
    let minutes: Int
    let difficulty: Difficulty
    /// 1 = budget, 2 = moderate, 3 = splurge
    let cost: Int
    let servings: Int
    let categories: [FoodCategory]
    let everyday: Everyday?
    let isVegetarian: Bool
    let summary: String
    let culture: String
    let ingredients: [String]
    let steps: [String]

    // Community recipes only.
    var author: String? = nil
    var authorHometown: String? = nil
    var story: String? = nil
    var communityPhotos: [String] = []
    var createdAt: Date? = nil

    var isCommunity: Bool { author != nil }

    var cuisine: Cuisine { RecipeData.cuisine(cuisineID) }
    var costLabel: String { String(repeating: "$", count: cost) }
    var timeLabel: String {
        minutes < 60 ? "\(minutes) min" : "\(minutes / 60) hr \(minutes % 60 == 0 ? "" : "\(minutes % 60) min")".trimmingCharacters(in: .whitespaces)
    }
}

enum Route: Hashable {
    case settings
    case search
    case category(FoodCategory)
    case everyday(Everyday)
    case startHere
    case allCategories
    case allEveryday
    case allCuisines
    case region(Region)
    case community
    case dietary
}
