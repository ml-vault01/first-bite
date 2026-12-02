import SwiftUI
import PhotosUI

/// Form for sharing a dish from where you're from, or a meal you know how to cook.
struct ShareRecipeView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    private static let otherCountry = "__other__"

    @State private var authorName = ""
    @State private var hometown = ""
    @State private var dishName = ""
    @State private var cuisineID = ""
    @State private var otherCountry = ""
    @State private var otherRegion: Region = .northAmerican
    @State private var story = ""
    @State private var summary = ""
    @State private var minutes = 30
    @State private var servings = 4
    @State private var difficulty: Difficulty = .beginner
    @State private var cost = 1
    @State private var categories: Set<FoodCategory> = []
    @State private var everyday: Everyday? = nil
    @State private var isVegetarian = false
    @State private var ingredients = [""]
    @State private var steps = [""]

    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var photos: [UIImage] = []

    @State private var errors: [String] = []
    @State private var saving = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Share a dish from where you're from, or a meal you know how to cook. Your recipe shows up in Discover and Cook Book with your name and story.")
                        .font(.subheadline).foregroundStyle(Theme.muted)
                        .listRowBackground(Color.clear)
                }

                if !errors.isEmpty {
                    Section {
                        ForEach(errors, id: \.self) { Label($0, systemImage: "exclamationmark.circle.fill") }
                            .foregroundStyle(Color.red)
                            .font(.subheadline)
                    }
                }

                Section("About you") {
                    TextField("Your name", text: $authorName)
                        .textContentType(.givenName)
                    TextField("Where you're from (e.g. Southfield, Michigan)", text: $hometown)
                }

                Section("The dish") {
                    TextField("Dish name", text: $dishName)
                    Picker("Country it's from", selection: $cuisineID) {
                        Text("Choose…").tag("")
                        ForEach(RecipeData.cuisines.sorted { $0.country < $1.country }) { c in
                            Text("\(c.flag) \(c.country)").tag(c.id)
                        }
                        Text("Another country…").tag(Self.otherCountry)
                    }
                    if cuisineID == Self.otherCountry {
                        TextField("Country", text: $otherCountry)
                        Picker("Region", selection: $otherRegion) {
                            ForEach(Region.allCases) { Text($0.rawValue).tag($0) }
                        }
                    }
                    TextField("One-line description", text: $summary, axis: .vertical)
                }

                Section {
                    TextField("Who taught you? When do you make it?", text: $story, axis: .vertical)
                        .lineLimit(3...8)
                } header: {
                    Text("Your story (optional)")
                } footer: {
                    Text("Shown on the recipe page so others learn where the dish comes from.")
                }

                Section("Photos") {
                    if !photos.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(Array(photos.enumerated()), id: \.offset) { i, image in
                                    Image(uiImage: image).resizable().scaledToFill()
                                        .frame(width: 90, height: 90)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                        .overlay(alignment: .topTrailing) {
                                            Button { photos.remove(at: i) } label: {
                                                Image(systemName: "xmark.circle.fill").font(.title3)
                                                    .symbolRenderingMode(.palette)
                                                    .foregroundStyle(.white, .black.opacity(0.6))
                                            }
                                            .padding(4)
                                            .accessibilityLabel("Remove photo \(i + 1)")
                                        }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    PhotosPicker(selection: $pickerItems, maxSelectionCount: 5, matching: .images) {
                        Label(photos.isEmpty ? "Add photos" : "Change photos", systemImage: "photo.on.rectangle.angled")
                    }
                }

                Section("Details") {
                    Stepper("Time: \(Recipe.label(minutes: minutes))", value: $minutes, in: 5...480, step: 5)
                    Stepper("Serves \(servings)", value: $servings, in: 1...20)
                    Picker("Level", selection: $difficulty) {
                        ForEach(Difficulty.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    Picker("Cost", selection: $cost) {
                        Text("$ Budget").tag(1)
                        Text("$$ Moderate").tag(2)
                        Text("$$$ Splurge").tag(3)
                    }
                    Toggle("Vegetarian", isOn: $isVegetarian)
                }

                Section("Category") {
                    ForEach(FoodCategory.allCases) { c in
                        Button {
                            if categories.contains(c) { categories.remove(c) } else { categories.insert(c) }
                        } label: {
                            HStack {
                                Text("\(c.emoji) \(c.rawValue)").foregroundStyle(Theme.ink)
                                Spacer()
                                if categories.contains(c) { Image(systemName: "checkmark").foregroundStyle(Theme.accent) }
                            }
                        }
                        .accessibilityAddTraits(categories.contains(c) ? .isSelected : [])
                    }
                    Picker("Everyday type", selection: $everyday) {
                        Text("None").tag(Everyday?.none)
                        ForEach(Everyday.allCases) { Text($0.rawValue).tag(Everyday?.some($0)) }
                    }
                }

                Section {
                    ForEach(ingredients.indices, id: \.self) { i in
                        TextField("e.g. 2 cups rice", text: $ingredients[i])
                    }
                    .onDelete { ingredients.remove(atOffsets: $0); if ingredients.isEmpty { ingredients = [""] } }
                    Button { ingredients.append("") } label: { Label("Add ingredient", systemImage: "plus.circle.fill") }
                } header: {
                    Text("Ingredients")
                } footer: {
                    Text("Swipe left on a line to delete it.")
                }

                Section("Steps") {
                    ForEach(steps.indices, id: \.self) { i in
                        HStack(alignment: .firstTextBaseline) {
                            Text("\(i + 1).").foregroundStyle(Theme.muted).monospacedDigit()
                            TextField("Describe this step. Include times like \"10 minutes\" to get a timer.", text: $steps[i], axis: .vertical)
                        }
                    }
                    .onDelete { steps.remove(atOffsets: $0); if steps.isEmpty { steps = [""] } }
                    Button { steps.append("") } label: { Label("Add step", systemImage: "plus.circle.fill") }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .tint(Theme.accent)
            .navigationTitle("Share a recipe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    if saving { ProgressView() } else { Button("Share") { Task { await save() } }.fontWeight(.semibold) }
                }
            }
            .onAppear { if authorName.isEmpty { authorName = state.profileName } }
            .onChange(of: pickerItems) { Task { await loadPhotos() } }
            .onChange(of: dishName) { errors = [] }
            .onChange(of: cuisineID) { errors = [] }
        }
    }

    private func loadPhotos() async {
        var loaded: [UIImage] = []
        for item in pickerItems {
            if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                loaded.append(image)
            }
        }
        photos = loaded
    }

    private func clean(_ list: [String]) -> [String] {
        list.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    private func save() async {
        let name = dishName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanIngredients = clean(ingredients)
        let cleanSteps = clean(steps)
        var problems: [String] = []
        if authorName.trimmingCharacters(in: .whitespaces).isEmpty { problems.append("Add your name.") }
        if name.isEmpty { problems.append("Add the dish name.") }
        if cuisineID.isEmpty || (cuisineID == Self.otherCountry && otherCountry.trimmingCharacters(in: .whitespaces).isEmpty) {
            problems.append("Choose the country the dish is from.")
        }
        if cleanIngredients.isEmpty { problems.append("Add at least one ingredient.") }
        if cleanSteps.isEmpty { problems.append("Add at least one step.") }
        errors = problems
        guard problems.isEmpty else { return }

        saving = true
        var newCuisine: Cuisine? = nil
        var chosenID = cuisineID
        if cuisineID == Self.otherCountry {
            let made = await CommunityStore.makeCuisine(country: otherCountry, region: otherRegion)
            if let existing = RecipeData.cuisines.first(where: { $0.country.caseInsensitiveCompare(made.country) == .orderedSame }) {
                chosenID = existing.id
            } else {
                newCuisine = made
                chosenID = made.id
            }
        }

        let recipe = Recipe(
            id: "community-\(UUID().uuidString)", name: name, cuisineID: chosenID, emoji: "🍽️",
            minutes: minutes, difficulty: difficulty, cost: cost, servings: servings,
            categories: FoodCategory.allCases.filter(categories.contains), everyday: everyday,
            isVegetarian: isVegetarian,
            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? "A home recipe shared by \(authorName)." : summary.trimmingCharacters(in: .whitespacesAndNewlines),
            culture: story.trimmingCharacters(in: .whitespacesAndNewlines),
            ingredients: cleanIngredients, steps: cleanSteps,
            author: authorName.trimmingCharacters(in: .whitespacesAndNewlines),
            authorHometown: hometown.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : hometown.trimmingCharacters(in: .whitespacesAndNewlines),
            story: story.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : story.trimmingCharacters(in: .whitespacesAndNewlines),
            communityPhotos: CommunityStore.shared.savePhotos(photos),
            createdAt: Date())
        CommunityStore.shared.add(recipe, newCuisine: newCuisine)
        saving = false
        dismiss()
    }
}

extension Recipe {
    static func label(minutes: Int) -> String {
        minutes < 60 ? "\(minutes) min" : (minutes % 60 == 0 ? "\(minutes / 60) hr" : "\(minutes / 60) hr \(minutes % 60) min")
    }
}

/// Call-to-action card that opens the share form.
struct ShareRecipeBanner: View {
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "fork.knife.circle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(Theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Share a dish from home").font(.serif(.headline, weight: .semibold)).foregroundStyle(Theme.ink)
                    Text("Teach others a meal from where you're from").font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: "plus").font(.headline).foregroundStyle(Theme.accent)
            }
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.accent.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showing) { ShareRecipeView() }
    }
}

/// All community recipes.
struct CommunityView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        let recipes = state.visible(CommunityStore.shared.recipes)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ShareRecipeBanner().padding(.horizontal, 20)
                if recipes.isEmpty {
                    ContentUnavailableView("No community recipes yet", systemImage: "person.2",
                                           description: Text("Be the first to share a dish from where you're from."))
                } else {
                    RecipeGrid(recipes: recipes)
                }
            }
            .padding(.vertical)
        }
        .screenBackground()
        .navigationTitle("From the community")
    }
}

/// "Shared by" card shown on community recipe pages.
struct CommunityCreditCard: View {
    let recipe: Recipe

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(String((recipe.author ?? "?").prefix(1)).uppercased())
                .font(.serif(.title2, weight: .semibold))
                .foregroundStyle(Color(hex: 0x2B2418))
                .frame(width: 46, height: 46)
                .background(Theme.mustard, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("Shared by \(recipe.author ?? "a home cook")").font(.headline).foregroundStyle(Theme.ink)
                if let hometown = recipe.authorHometown {
                    Label(hometown, systemImage: "mappin.and.ellipse").font(.subheadline).foregroundStyle(Theme.muted)
                }
                if let story = recipe.story {
                    Text("\u{201C}\(story)\u{201D}").font(.serif(.body)).italic().foregroundStyle(Theme.ink)
                        .padding(.top, 4)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}
