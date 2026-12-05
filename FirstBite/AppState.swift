import SwiftUI
import Observation

enum SkillPreference: String, CaseIterable, Identifiable {
    case beginner = "Beginner", intermediate = "Intermediate"
    var id: String { rawValue }
}

enum UnitPreference: String, CaseIterable, Identifiable {
    case us = "US cups", metric = "Metric"
    var id: String { rawValue }
}

enum AppearancePreference: String, CaseIterable, Identifiable {
    case system = "System", light = "Light", dark = "Dark"
    var id: String { rawValue }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

/// App-wide state, saved to UserDefaults so it survives relaunches.
@Observable
final class AppState {
    @ObservationIgnored private let defaults = UserDefaults.standard

    var savedIDs: [String] { didSet { defaults.set(savedIDs, forKey: "savedIDs") } }
    var cookedIDs: [String] { didSet { defaults.set(cookedIDs, forKey: "cookedIDs") } }
    var profileName: String { didSet { defaults.set(profileName, forKey: "profileName") } }
    /// The profile photo, if the person chose one. Saved as a file on this device.
    private(set) var avatar: UIImage?
    var skill: SkillPreference { didSet { defaults.set(skill.rawValue, forKey: "skill") } }
    /// 0 means no limit.
    var maxMinutes: Int { didSet { defaults.set(maxMinutes, forKey: "maxMinutes") } }
    var budgetFirst: Bool { didSet { defaults.set(budgetFirst, forKey: "budgetFirst") } }
    var diets: Set<Diet> { didSet { defaults.set(diets.map(\.rawValue).sorted(), forKey: "diets") } }
    var units: UnitPreference { didSet { defaults.set(units.rawValue, forKey: "units") } }
    var captions: Bool { didSet { defaults.set(captions, forKey: "captions") } }
    var autoplay: Bool { didSet { defaults.set(autoplay, forKey: "autoplay") } }
    var appearance: AppearancePreference { didSet { defaults.set(appearance.rawValue, forKey: "appearance") } }
    var keepScreenOn: Bool { didSet { defaults.set(keepScreenOn, forKey: "keepScreenOn") } }

    init() {
        let d = UserDefaults.standard
        d.register(defaults: [
            "savedIDs": ["lasagna", "mongolian-beef", "tacos", "burritos"],
            "cookedIDs": [String](),
            "profileName": "Tyler",
            "skill": SkillPreference.beginner.rawValue,
            "maxMinutes": 30,
            "budgetFirst": true,
            "diets": [String](),
            "units": UnitPreference.us.rawValue,
            "captions": true,
            "autoplay": false,
            "appearance": AppearancePreference.system.rawValue,
            "keepScreenOn": true,
        ])
        savedIDs = d.stringArray(forKey: "savedIDs") ?? []
        cookedIDs = d.stringArray(forKey: "cookedIDs") ?? []
        profileName = d.string(forKey: "profileName") ?? "Tyler"
        avatar = UIImage(contentsOfFile: Self.avatarURL.path)
        skill = SkillPreference(rawValue: d.string(forKey: "skill") ?? "") ?? .beginner
        maxMinutes = d.integer(forKey: "maxMinutes")
        budgetFirst = d.bool(forKey: "budgetFirst")
        var saved = Set((d.stringArray(forKey: "diets") ?? []).compactMap(Diet.init(rawValue:)))
        // Earlier versions had a single "Vegetarian" choice.
        if d.string(forKey: "diet") == "Vegetarian" { saved.insert(.vegetarian); d.removeObject(forKey: "diet") }
        diets = saved
        units = UnitPreference(rawValue: d.string(forKey: "units") ?? "") ?? .us
        captions = d.bool(forKey: "captions")
        autoplay = d.bool(forKey: "autoplay")
        appearance = AppearancePreference(rawValue: d.string(forKey: "appearance") ?? "") ?? .system
        keepScreenOn = d.bool(forKey: "keepScreenOn")
    }

    // MARK: Profile

    private static var avatarURL: URL { URL.documentsDirectory.appending(path: "profile-photo.jpg") }

    /// One or two letters for when there's no photo, like "TL" for "Tyler Lee".
    var initials: String {
        let parts = profileName.split(separator: " ").prefix(2)
        let letters = parts.compactMap { $0.first }.map(String.init).joined().uppercased()
        return letters.isEmpty ? "?" : letters
    }

    func setAvatar(_ image: UIImage?) {
        guard let image else {
            try? FileManager.default.removeItem(at: Self.avatarURL)
            avatar = nil
            return
        }
        let resized = image.resizedToFit(600)
        if let data = resized.jpegData(compressionQuality: 0.85) {
            try? data.write(to: Self.avatarURL, options: .atomic)
            avatar = resized
        }
    }

    // MARK: Saves

    func isSaved(_ recipe: Recipe) -> Bool { savedIDs.contains(recipe.id) }

    func toggleSave(_ recipe: Recipe) {
        if let i = savedIDs.firstIndex(of: recipe.id) { savedIDs.remove(at: i) } else { savedIDs.insert(recipe.id, at: 0) }
    }

    var savedRecipes: [Recipe] { savedIDs.compactMap(RecipeData.recipe) }

    // MARK: Cooked

    func isCooked(_ recipe: Recipe) -> Bool { cookedIDs.contains(recipe.id) }

    func toggleCooked(_ recipe: Recipe) {
        if let i = cookedIDs.firstIndex(of: recipe.id) { cookedIDs.remove(at: i) } else { cookedIDs.append(recipe.id) }
    }

    var countriesCooked: Int {
        Set(cookedIDs.compactMap(RecipeData.recipe).map(\.cuisineID)).count
    }

    // MARK: Preferences applied to lists

    /// Hides dishes that don't fit the dietary needs turned on in Settings.
    func visible(_ recipes: [Recipe]) -> [Recipe] {
        diets.isEmpty ? recipes : recipes.filter { $0.suits(all: diets) }
    }

    /// "Vegan, gluten-free" when any filters are on, otherwise nil.
    var dietSummary: String? {
        diets.isEmpty ? nil : Diet.allCases.filter(diets.contains).map(\.rawValue).joined(separator: ", ")
    }

    /// The "Start here" picks: fits the skill level, time limit and diet, cheapest first if budget-friendly is on.
    var starterRecipes: [Recipe] {
        var list = visible(RecipeData.recipes)
        if maxMinutes > 0 { list = list.filter { $0.minutes <= maxMinutes } }
        if skill == .beginner { list = list.filter { $0.difficulty == .beginner } }
        list.sort { a, b in
            budgetFirst ? (a.cost, a.minutes) < (b.cost, b.minutes) : a.minutes < b.minutes
        }
        return list
    }

    func signOut() {
        for key in ["savedIDs", "cookedIDs", "profileName", "skill", "maxMinutes", "budgetFirst", "diets", "diet", "units", "captions", "autoplay", "appearance", "keepScreenOn"] {
            defaults.removeObject(forKey: key)
        }
        let fresh = AppState()
        setAvatar(nil)
        CommunityStore.shared.removeAll()
        savedIDs = []
        cookedIDs = []
        profileName = fresh.profileName
        skill = fresh.skill
        maxMinutes = fresh.maxMinutes
        budgetFirst = fresh.budgetFirst
        diets = fresh.diets
        units = fresh.units
        captions = fresh.captions
        autoplay = fresh.autoplay
        appearance = fresh.appearance
        keepScreenOn = fresh.keepScreenOn
    }
}
