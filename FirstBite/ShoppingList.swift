import SwiftUI
import EventKit

/// Sends recipe ingredients to a "First Bite Shopping" list in the Reminders app.
@MainActor
final class ShoppingList {
    static let shared = ShoppingList()
    static let listName = "First Bite Shopping"

    enum Outcome {
        case added(count: Int, alreadyThere: Int)
        case denied
        case failed(String)
    }

    private let store = EKEventStore()

    func add(_ items: [String], for recipe: Recipe) async -> Outcome {
        do {
            guard try await store.requestFullAccessToReminders() else { return .denied }
        } catch {
            return .failed(error.localizedDescription)
        }
        guard let list = findOrCreateList() else {
            return .failed("Couldn't create a list in Reminders. Check that Reminders is turned on in iCloud settings.")
        }
        let existing = await incompleteTitles(in: list)
        var added = 0, skipped = 0
        do {
            for item in items {
                if existing.contains(item.lowercased()) { skipped += 1; continue }
                let reminder = EKReminder(eventStore: store)
                reminder.title = item
                reminder.notes = "For \(recipe.name) · First Bite"
                reminder.calendar = list
                try store.save(reminder, commit: false)
                added += 1
            }
            try store.commit()
        } catch {
            return .failed(error.localizedDescription)
        }
        return .added(count: added, alreadyThere: skipped)
    }

    private func findOrCreateList() -> EKCalendar? {
        if let existing = store.calendars(for: .reminder).first(where: { $0.title == Self.listName }) {
            return existing
        }
        let list = EKCalendar(for: .reminder, eventStore: store)
        list.title = Self.listName
        list.cgColor = UIColor(Theme.accent).cgColor
        list.source = store.defaultCalendarForNewReminders()?.source
            ?? store.sources.first { $0.sourceType == .calDAV || $0.sourceType == .local }
        guard list.source != nil else { return nil }
        do { try store.saveCalendar(list, commit: true) } catch { return nil }
        return list
    }

    /// Names already on the list, so tapping twice doesn't add duplicates.
    private func incompleteTitles(in list: EKCalendar) async -> Set<String> {
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: [list])
        return await withCheckedContinuation { continuation in
            store.fetchReminders(matching: predicate) { reminders in
                continuation.resume(returning: Set((reminders ?? []).map { $0.title.lowercased() }))
            }
        }
    }
}

/// Sheet for choosing which ingredients to send to Reminders.
struct AddToShoppingListView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let recipe: Recipe

    @State private var selected: Set<Int>
    @State private var working = false
    @State private var outcome: ShoppingList.Outcome?

    init(recipe: Recipe) {
        self.recipe = recipe
        _selected = State(initialValue: Set(recipe.ingredients.indices))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Array(recipe.ingredients.enumerated()), id: \.offset) { i, item in
                        Button {
                            if selected.contains(i) { selected.remove(i) } else { selected.insert(i) }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: selected.contains(i) ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(selected.contains(i) ? Theme.accent : Theme.muted)
                                Text(item).foregroundStyle(Theme.ink)
                                Spacer()
                            }
                            .frame(minHeight: 36)
                        }
                        .accessibilityAddTraits(selected.contains(i) ? .isSelected : [])
                    }
                } header: {
                    Text("Uncheck anything you already have")
                } footer: {
                    Text("Items go to a list called \"\(ShoppingList.listName)\" in the Reminders app, so they show up on your other Apple devices too.")
                }

                if let outcome { resultSection(outcome) }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .tint(Theme.accent)
            .navigationTitle("Shopping list")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .safeAreaInset(edge: .bottom) {
                Button { Task { await send() } } label: {
                    Group {
                        if working { ProgressView().tint(.white) }
                        else { Label("Add \(selected.count) to Reminders", systemImage: "cart.badge.plus") }
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .disabled(selected.isEmpty || working)
                .padding(.horizontal, 20).padding(.bottom, 8)
            }
        }
    }

    @ViewBuilder
    private func resultSection(_ outcome: ShoppingList.Outcome) -> some View {
        Section {
            switch outcome {
            case .added(let count, let skipped):
                Label(count == 0 ? "Everything was already on your list."
                      : "Added \(count) item\(count == 1 ? "" : "s") to Reminders\(skipped > 0 ? " (\(skipped) already there)" : "").",
                      systemImage: "checkmark.circle.fill")
                    .foregroundStyle(Color(hex: 0x4E7F33))
                Button("Open Reminders") {
                    if let url = URL(string: "x-apple-reminderkit://") { openURL(url) }
                }
            case .denied:
                Label("First Bite needs access to Reminders to add your shopping list.", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Theme.accent)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            case .failed(let message):
                Label(message, systemImage: "exclamationmark.triangle.fill").foregroundStyle(Theme.accent)
            }
        }
    }

    private func send() async {
        working = true
        let items = selected.sorted().map { recipe.ingredients[$0] }
        outcome = await ShoppingList.shared.add(items, for: recipe)
        working = false
    }
}
