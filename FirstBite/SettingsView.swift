import SwiftUI
import PhotosUI

struct SettingsView: View {
    @Environment(AppState.self) private var state
    @Environment(\.openURL) private var openURL
    @State private var confirmSignOut = false

    var body: some View {
        @Bindable var state = state

        List {
            Section {
                NavigationLink {
                    ProfileView()
                } label: {
                    HStack(spacing: 14) {
                        AvatarView(size: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(state.profileName).font(.serif(.title2, weight: .semibold))
                            Text("\(state.cookedIDs.count) dishes cooked | \(state.countriesCooked) countries")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }

            Section("Cooking preferences") {
                Picker("Skill level", selection: $state.skill) {
                    ForEach(SkillPreference.allCases) { Text($0.rawValue).tag($0) }
                }
                Picker("Max cook time", selection: $state.maxMinutes) {
                    ForEach([15, 20, 30, 45, 60], id: \.self) { Text("\($0) min").tag($0) }
                    Text("No limit").tag(0)
                }
                Toggle("Budget-friendly first", isOn: $state.budgetFirst)
                NavigationLink {
                    DietaryNeedsView()
                } label: {
                    LabeledContent("Dietary needs") {
                        Text(state.diets.isEmpty ? "None" : "\(state.diets.count) on")
                            .foregroundStyle(Theme.muted)
                    }
                }
                Picker("Units", selection: $state.units) {
                    ForEach(UnitPreference.allCases) { Text($0.rawValue).tag($0) }
                }
            }

            Section("Accessibility and display") {
                Toggle("Captions on videos", isOn: $state.captions)
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                } label: {
                    LabeledContent("Text size") {
                        HStack(spacing: 4) {
                            Text("Use iPhone setting")
                            Image(systemName: "arrow.up.forward.app")
                        }
                    }
                }
                .foregroundStyle(Theme.ink)
                Picker("Appearance", selection: $state.appearance) {
                    ForEach(AppearancePreference.allCases) { Text($0.rawValue).tag($0) }
                }
                Toggle("Autoplay videos", isOn: $state.autoplay)
                Toggle("Keep screen on while cooking", isOn: $state.keepScreenOn)
            }

            Section("About") {
                NavigationLink("Help and feedback") { InfoView(title: "Help and feedback", text: Self.helpText) }
                NavigationLink("Privacy") { InfoView(title: "Privacy", text: Self.privacyText) }
                NavigationLink("Photo credits") { PhotoCreditsView() }
                Button("Sign out", role: .destructive) { confirmSignOut = true }
            }

            Section {
                Text("First Bite · Popular recipes around the world\nVersion 1.0")
                    .font(.caption).foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .listRowBackground(Color.clear)
            }
        }
        .tint(Theme.accent)
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle("Profile and settings")
        .confirmationDialog("Sign out of First Bite?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) { state.signOut() }
        } message: {
            Text("This clears your saved recipes, cooked dishes, preferences, profile photo and the recipes and photos you shared on this iPhone.")
        }
    }

    static let helpText = """
    New to cooking? Open Discover and start with the "Start here" row. Those dishes match your skill level, time limit and budget.

    Tap a flag on the map to see dishes from that country. Tap the bookmark on any recipe to save it, and tap "I cooked this" when you've made it.

    Have an idea or found a problem? Tell your team lead or send feedback through TestFlight.
    """

    static let privacyText = """
    First Bite keeps your saved recipes, preferences, profile photo and the recipes you share only on this iPhone. Nothing is sent to a server.

    Signing out deletes them from this device.
    """
}

struct ProfileView: View {
    @Environment(AppState.self) private var state
    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        @Bindable var state = state
        Form {
            Section {
                VStack(spacing: 12) {
                    AvatarView(size: 110)
                    HStack(spacing: 16) {
                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Label(state.avatar == nil ? "Add photo" : "Change photo", systemImage: "camera")
                                .font(.subheadline.weight(.semibold))
                        }
                        if state.avatar != nil {
                            Button("Remove", role: .destructive) { state.setAvatar(nil) }
                                .font(.subheadline)
                        }
                    }
                    if state.avatar == nil {
                        Text("Without a photo, your initials show instead.")
                            .font(.footnote).foregroundStyle(Theme.muted)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }
            Section("Name") {
                TextField("Your name", text: $state.profileName)
                    .textInputAutocapitalization(.words)
            }
            Section("Dishes you've cooked") {
                let cooked = state.cookedIDs.compactMap(RecipeData.recipe)
                if cooked.isEmpty {
                    Text("Tap \"I cooked this\" on a recipe to add it here.").foregroundStyle(Theme.muted)
                } else {
                    ForEach(cooked) { r in
                        Label("\(r.name) \(r.cuisine.flag)", systemImage: "checkmark.circle.fill")
                    }
                }
            }
        }
        .tint(Theme.accent)
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle("Profile")
        .onChange(of: pickerItem) {
            Task {
                if let data = try? await pickerItem?.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    state.setAvatar(image)
                }
                pickerItem = nil
            }
        }
    }
}

struct InfoView: View {
    let title: String
    let text: String

    var body: some View {
        ScrollView {
            Text(text).foregroundStyle(Theme.ink).padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .screenBackground()
        .navigationTitle(title)
    }
}

struct PhotoCreditsView: View {
    var body: some View {
        List {
            Section {
                Text("Food photos come from Wikimedia Commons and are used under the licenses shown. Tap a photo to see its source page.")
                    .font(.footnote).foregroundStyle(Theme.muted)
                    .listRowBackground(Color.clear)
            }
            ForEach(PhotoCredits.all) { credit in
                Link(destination: credit.sourceURL) {
                    HStack(spacing: 12) {
                        DishArt(emoji: "", tint: 0xE6D6B4, photo: "photo-\(credit.id)", size: 52, corner: 10)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(RecipeData.recipe(credit.recipeID)?.name ?? credit.recipeID).font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.ink)
                            Text("\(credit.author) · \(credit.license)").font(.caption).foregroundStyle(Theme.muted)
                            Text(credit.fileName).font(.caption2).foregroundStyle(Theme.muted).lineLimit(1)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle("Photo credits")
    }
}

struct DietaryNeedsView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        List {
            Section {
                ForEach(Diet.allCases) { diet in
                    Toggle(isOn: Binding(
                        get: { state.diets.contains(diet) },
                        set: { on in if on { state.diets.insert(diet) } else { state.diets.remove(diet) } }
                    )) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(diet.rawValue)
                                Text(diet.detail).font(.caption).foregroundStyle(Theme.muted)
                            }
                        } icon: {
                            Image(systemName: diet.symbol).foregroundStyle(Theme.accent)
                        }
                    }
                }
            } header: {
                Text("Only show dishes that fit")
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Turn on more than one and a dish has to fit all of them.")
                    Text("Dishes are checked against their listed ingredients. This is a guide, not a guarantee: always check labels and ask about cross-contact if you have an allergy.")
                }
            }

            if state.diets.contains(.halal) || state.diets.contains(.kosher) {
                Section {
                    Label {
                        Text("Halal and kosher also depend on how food is sourced and prepared, which First Bite can't check. The filters hide dishes whose ingredients don't fit, and recipes remind you to buy certified meat and other ingredients. When in doubt, ask your community or certifier.")
                            .font(.footnote)
                    } icon: {
                        Image(systemName: "checkmark.seal").foregroundStyle(Theme.accent)
                    }
                }
            }

            if !state.diets.isEmpty {
                Section {
                    let count = state.visible(RecipeData.recipes).count
                    Label("\(count) of \(RecipeData.recipes.count) dishes match", systemImage: "checkmark.circle")
                    Button("Turn all off", role: .destructive) { state.diets = [] }
                }
            }
        }
        .tint(Theme.accent)
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle("Dietary needs")
    }
}
