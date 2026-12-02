import Foundation

/// Dietary needs people can turn on to hide dishes that don't fit.
enum Diet: String, CaseIterable, Identifiable, Codable, Hashable {
    case vegetarian = "Vegetarian"
    case vegan = "Vegan"
    case pescatarian = "Pescatarian"
    case glutenFree = "Gluten-free"
    case dairyFree = "Dairy-free"
    case eggFree = "Egg-free"
    case nutFree = "Nut-free"
    case noPork = "No pork"
    case noShellfish = "No shellfish"
    case halal = "Halal-friendly"
    case kosher = "Kosher-friendly"

    var id: String { rawValue }

    var detail: String {
        switch self {
        case .vegetarian: "No meat, poultry, fish or shellfish"
        case .vegan: "No animal products, including dairy and eggs"
        case .pescatarian: "No meat or poultry. Fish and shellfish are fine"
        case .glutenFree: "No wheat, flour, bread, pasta or soy sauce"
        case .dairyFree: "No milk, cheese, butter, cream or yogurt"
        case .eggFree: "No eggs"
        case .nutFree: "No peanuts or tree nuts"
        case .noPork: "No pork, ham, bacon or sausage"
        case .noShellfish: "No shrimp, crab or other shellfish"
        case .halal: "No pork, alcohol or gelatin. Use halal-certified meat"
        case .kosher: "No pork or shellfish, and no meat with dairy or fish. Use kosher-certified ingredients"
        }
    }

    var symbol: String {
        switch self {
        case .vegetarian: "leaf"
        case .vegan: "leaf.fill"
        case .pescatarian: "fish"
        case .glutenFree: "laurel.leading"
        case .dairyFree: "drop"
        case .eggFree: "oval"
        case .nutFree: "allergens"
        case .noPork: "nosign"
        case .noShellfish: "water.waves"
        case .halal: "moon.stars"
        case .kosher: "checkmark.seal"
        }
    }
}

/// What a dish contains, worked out from its ingredient list.
struct IngredientFlags: OptionSet, Hashable {
    let rawValue: Int
    static let meat = IngredientFlags(rawValue: 1 << 0)       // beef, chicken, pork, lamb and so on
    static let fish = IngredientFlags(rawValue: 1 << 1)
    static let shellfish = IngredientFlags(rawValue: 1 << 2)
    static let dairy = IngredientFlags(rawValue: 1 << 3)
    static let eggs = IngredientFlags(rawValue: 1 << 4)
    static let gluten = IngredientFlags(rawValue: 1 << 5)
    static let nuts = IngredientFlags(rawValue: 1 << 6)
    static let pork = IngredientFlags(rawValue: 1 << 7)
    static let alcohol = IngredientFlags(rawValue: 1 << 8)
    static let gelatin = IngredientFlags(rawValue: 1 << 9)

    /// Words to show on the recipe page, in a friendly order.
    var labels: [String] {
        var out: [String] = []
        if contains(.meat) { out.append("meat") }
        if contains(.pork) { out.append("pork") }
        if contains(.fish) { out.append("fish") }
        if contains(.shellfish) { out.append("shellfish") }
        if contains(.dairy) { out.append("dairy") }
        if contains(.eggs) { out.append("eggs") }
        if contains(.gluten) { out.append("gluten") }
        if contains(.nuts) { out.append("nuts") }
        if contains(.alcohol) { out.append("alcohol") }
        if contains(.gelatin) { out.append("gelatin") }
        return out
    }
}

extension IngredientFlags {
    private static let rules: [(IngredientFlags, [String])] = [
        (.meat, ["beef", "steak", "chicken", "pork", "ham", "bacon", "lamb", "sausage", "chorizo", "turkey",
                 "sirloin", "veal", "prosciutto", "pancetta", "lard", "mutton", "goat", "duck", "gelatin"]),
        (.pork, ["pork", "ham", "bacon", "sausage", "chorizo", "prosciutto", "pancetta", "lard"]),
        (.fish, ["fish", "salmon", "tuna", "cod", "anchovy", "anchovies", "sardine", "dashi", "bonito", "tilapia"]),
        (.shellfish, ["shrimp", "prawn", "prawns", "crab", "lobster", "clam", "clams", "mussel", "mussels",
                      "squid", "oyster", "oysters", "scallop", "scallops"]),
        (.dairy, ["milk", "cheese", "butter", "cream", "yogurt", "yoghurt", "ghee", "parmesan", "mozzarella",
                  "ricotta", "feta", "gruyere", "gruyère", "queso", "whey", "paneer", "custard"]),
        (.eggs, ["egg", "eggs", "mayonnaise", "mayo"]),
        (.gluten, ["flour", "bread", "pita", "naan", "pasta", "spaghetti", "noodles", "lasagna", "lasagne", "couscous",
                   "breadcrumbs", "panko", "barley", "seitan", "cracker", "crackers", "soy sauce", "tortilla", "tortillas",
                   "wheat", "semolina", "bulgur", "farro", "rye", "beer"]),
        (.alcohol, ["wine", "beer", "mirin", "sake", "rum", "brandy", "vodka", "whiskey", "whisky", "bourbon",
                    "liqueur", "cognac", "sherry", "shaoxing", "champagne", "cider"]),
        (.gelatin, ["gelatin", "gelatine"]),
        (.nuts, ["peanut", "peanuts", "almond", "almonds", "walnut", "walnuts", "cashew", "cashews", "pecan", "pecans",
                 "pistachio", "pistachios", "hazelnut", "hazelnuts", "macadamia", "pine nuts", "nut"]),
    ]

    /// Phrases that look like an allergen but aren't one. They're removed before checking.
    private static let safePhrases = [
        "coconut milk", "coconut cream", "coconut butter", "peanut butter", "almond milk", "oat milk", "soy milk",
        "cocoa butter", "cream of tartar", "wine vinegar", "rice vinegar", "cider vinegar", "rice wine vinegar", "cooking wine vinegar", "butternut", "eggplant", "nutmeg", "tapioca flour", "rice flour",
        "corn flour", "chickpea flour", "almond flour", "cornstarch", "rice noodles", "glass noodles",
        "cellophane noodles", "corn tortillas", "corn tortilla", "peanut oil", "fish-free", "vegetable broth",
        "vegetarian dashi", "vegan butter", "vegan cheese", "plant-based",
    ]

    static func from(_ ingredients: [String]) -> IngredientFlags {
        var flags: IngredientFlags = []
        for raw in ingredients {
            var text = " " + raw.lowercased() + " "
            for phrase in safePhrases { text = text.replacingOccurrences(of: phrase, with: " ") }
            let words = Set(text.split(whereSeparator: { !$0.isLetter && $0 != "-" }).map(String.init))
            for (flag, keywords) in rules where !flags.contains(flag) {
                for keyword in keywords {
                    let hit = keyword.contains(" ") ? text.contains(keyword) : words.contains(keyword)
                    if hit { flags.insert(flag); break }
                }
            }
        }
        return flags
    }
}

extension Recipe {
    /// What this dish contains, based on its listed ingredients.
    var flags: IngredientFlags { IngredientFlags.from(ingredients) }

    func suits(_ diet: Diet) -> Bool {
        let f = flags
        switch diet {
        case .vegetarian: return isVegetarian && !f.contains(.meat) && !f.contains(.fish) && !f.contains(.shellfish)
        case .vegan: return suits(.vegetarian) && !f.contains(.dairy) && !f.contains(.eggs)
        case .pescatarian: return !f.contains(.meat)
        case .glutenFree: return !f.contains(.gluten)
        case .dairyFree: return !f.contains(.dairy)
        case .eggFree: return !f.contains(.eggs)
        case .nutFree: return !f.contains(.nuts)
        case .noPork: return !f.contains(.pork)
        case .noShellfish: return !f.contains(.shellfish)
        case .halal: return !f.contains(.pork) && !f.contains(.alcohol) && !f.contains(.gelatin)
        case .kosher:
            return !f.contains(.pork) && !f.contains(.shellfish) && !f.contains(.gelatin)
                && !(f.contains(.meat) && f.contains(.dairy))
                && !(f.contains(.meat) && f.contains(.fish))
        }
    }

    func suits(all diets: Set<Diet>) -> Bool { diets.allSatisfy(suits) }

    /// Diets this dish fits, for showing on the recipe page.
    var suitableDiets: [Diet] { Diet.allCases.filter(suits) }
}

extension Recipe {
    /// Short buying reminders for the halal and kosher filters.
    func sourcingNotes(for diets: Set<Diet>) -> [String] {
        let f = flags
        var notes: [String] = []
        if diets.contains(.halal), f.contains(.meat) {
            notes.append("Buy halal-certified meat for this dish.")
        }
        if diets.contains(.kosher) {
            var items: [String] = []
            if f.contains(.meat) { items.append("meat") }
            if f.contains(.dairy) { items.append("cheese and dairy") }
            if f.contains(.alcohol) { items.append("wine") }
            if !items.isEmpty { notes.append("Look for kosher-certified \(items.joined(separator: " and ")).") }
        }
        return notes
    }
}
