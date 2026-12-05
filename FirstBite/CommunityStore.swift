import SwiftUI
import UIKit
import CoreLocation

/// Recipes people add themselves ("a dish from where I'm from"). Saved on this device only for now.
@Observable
final class CommunityStore {
    static let shared = CommunityStore()

    private(set) var recipes: [Recipe] = []
    private(set) var cuisines: [Cuisine] = []

    private struct SavedData: Codable {
        var recipes: [Recipe]
        var cuisines: [Cuisine]
    }

    private static var folder: URL {
        URL.documentsDirectory.appending(path: "Community", directoryHint: .isDirectory)
    }
    private static var dataURL: URL { folder.appending(path: "recipes.json") }

    static func photoURL(for name: String) -> URL {
        folder.appending(path: "\(name).jpg")
    }

    init() {
        guard let data = try? Data(contentsOf: Self.dataURL),
              let saved = try? JSONDecoder().decode(SavedData.self, from: data) else { return }
        recipes = saved.recipes
        cuisines = saved.cuisines
    }

    private func persist() {
        try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(SavedData(recipes: recipes, cuisines: cuisines)) {
            try? data.write(to: Self.dataURL, options: .atomic)
        }
    }

    /// Saves photos as JPEGs on the device and returns their names.
    func savePhotos(_ images: [UIImage]) -> [String] {
        try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        return images.compactMap { image in
            let name = "community-\(UUID().uuidString)"
            guard let data = image.resizedToFit(1600).jpegData(compressionQuality: 0.8) else { return nil }
            do { try data.write(to: Self.photoURL(for: name), options: .atomic) } catch { return nil }
            return name
        }
    }

    func add(_ recipe: Recipe, newCuisine: Cuisine?) {
        if let newCuisine, !cuisines.contains(where: { $0.id == newCuisine.id }),
           !RecipeData.builtInCuisines.contains(where: { $0.id == newCuisine.id }) {
            cuisines.append(newCuisine)
        }
        recipes.insert(recipe, at: 0)
        persist()
    }

    func delete(_ recipe: Recipe) {
        recipes.removeAll { $0.id == recipe.id }
        for name in recipe.communityPhotos {
            try? FileManager.default.removeItem(at: Self.photoURL(for: name))
        }
        // Drop countries that no longer have any dishes.
        cuisines.removeAll { c in !recipes.contains { $0.cuisineID == c.id } }
        persist()
    }

    /// Removes every shared recipe, its photos and any countries added for them. Used when signing out.
    func removeAll() {
        recipes = []
        cuisines = []
        try? FileManager.default.removeItem(at: Self.folder)
    }

    /// Builds a cuisine for a country that isn't in the app yet, placing it on the map when possible.
    static func makeCuisine(country: String, region: Region) async -> Cuisine {
        let trimmed = country.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = "community-" + trimmed.lowercased().replacingOccurrences(of: " ", with: "-")
        let placemark = try? await CLGeocoder().geocodeAddressString(trimmed).first
        let flag = placemark?.isoCountryCode.map(Self.flag(for:)) ?? "🌍"
        let palette: [UInt32] = [0xF6D36B, 0xF3B97A, 0xC6E2B4, 0xBFE0D6, 0xC8D3F0, 0xF1C6CF, 0xE9D3B0]
        return Cuisine(id: id, name: placemark?.country.map(Self.demonym(for:)) ?? trimmed,
                       country: placemark?.country ?? trimmed, region: region, flag: flag,
                       tint: palette[abs(trimmed.hashValue) % palette.count],
                       latitude: placemark?.location?.coordinate.latitude ?? 0,
                       longitude: placemark?.location?.coordinate.longitude ?? 0,
                       blurb: "Dishes shared by home cooks from \(placemark?.country ?? trimmed).",
                       showsOnMap: placemark?.location != nil)
    }

    static func flag(for countryCode: String) -> String {
        countryCode.uppercased().unicodeScalars.compactMap { UnicodeScalar(127397 + $0.value) }
            .map(String.init).joined()
    }

    /// Keeps the country name; good enough for headings like "Jamaica Dishes".
    private static func demonym(for country: String) -> String { country }
}

extension UIImage {
    func resizedToFit(_ maxSide: CGFloat) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > maxSide else { return self }
        let scale = maxSide / longest
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        return UIGraphicsImageRenderer(size: newSize).image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}
