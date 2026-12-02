import SwiftUI
import EventKit

/// Adds "cook this dish" events to the Apple Calendar.
@MainActor
final class MealPlanner {
    static let shared = MealPlanner()
    private let store = EKEventStore()

    enum Alert: String, CaseIterable, Identifiable {
        case none = "No alert"
        case atStart = "At start time"
        case thirtyMinutes = "30 minutes before"
        case oneHour = "1 hour before"
        case oneDay = "1 day before (time to shop)"
        var id: String { rawValue }

        /// Seconds before the start, or nil for no alert.
        var secondsBefore: TimeInterval? {
            switch self {
            case .none: nil
            case .atStart: 0
            case .thirtyMinutes: 30 * 60
            case .oneHour: 60 * 60
            case .oneDay: 24 * 60 * 60
            }
        }
    }

    enum Outcome {
        case added(Date)
        case denied
        case failed(String)
    }

    /// Only asks for permission to add events, so First Bite can't read the user's calendar.
    func plan(_ recipe: Recipe, start: Date, minutes: Int, alert: Alert) async -> Outcome {
        do {
            guard try await store.requestWriteOnlyAccessToEvents() else { return .denied }
        } catch {
            return .failed(error.localizedDescription)
        }
        guard let calendar = store.defaultCalendarForNewEvents else {
            return .failed("There's no calendar to add this to. Open the Calendar app and make sure one is turned on.")
        }
        let event = EKEvent(eventStore: store)
        event.title = "Cook \(recipe.name)"
        event.startDate = start
        event.endDate = start.addingTimeInterval(TimeInterval(minutes * 60))
        event.calendar = calendar
        event.url = URL(string: "firstbite://recipe/\(recipe.id)")
        event.notes = """
        \(recipe.summary)

        Ingredients:
        \(recipe.ingredients.map { "• \($0)" }.joined(separator: "\n"))

        Tap the link to open the recipe in First Bite.
        """
        if let seconds = alert.secondsBefore {
            event.addAlarm(EKAlarm(relativeOffset: -seconds))
        }
        do {
            try store.save(event, span: .thisEvent, commit: true)
        } catch {
            return .failed(error.localizedDescription)
        }
        return .added(start)
    }
}

/// Sheet for picking when to cook a dish.
struct PlanMealView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let recipe: Recipe

    @State private var start: Date = PlanMealView.nextEvening()
    @State private var minutes: Int
    @State private var alert: MealPlanner.Alert = .oneHour
    @State private var working = false
    @State private var outcome: MealPlanner.Outcome?

    init(recipe: Recipe) {
        self.recipe = recipe
        _minutes = State(initialValue: max(15, Int((Double(recipe.minutes) / 15).rounded(.up)) * 15))
    }

    /// 6 pm today, or 6 pm tomorrow if it's already past.
    static func nextEvening(daysAhead: Int = 0) -> Date {
        let cal = Calendar.current
        var date = cal.date(bySettingHour: 18, minute: 0, second: 0, of: .now) ?? .now
        if date < .now { date = cal.date(byAdding: .day, value: 1, to: date) ?? date }
        return cal.date(byAdding: .day, value: daysAhead, to: date) ?? date
    }

    private static func nextSaturday() -> Date {
        let cal = Calendar.current
        let next = cal.nextDate(after: .now, matching: DateComponents(hour: 17, minute: 0, weekday: 7),
                                matchingPolicy: .nextTime) ?? .now
        return next
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        DishArt(emoji: recipe.emoji, tint: recipe.cuisine.tint, photo: recipe.photo, size: 56, corner: 12)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(recipe.name).font(.serif(.headline, weight: .semibold)).foregroundStyle(Theme.ink)
                            Text("\(recipe.cuisine.flag) \(recipe.cuisine.name) · about \(recipe.timeLabel)")
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                }

                Section("When will you cook it?") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            quickPick(Calendar.current.isDateInToday(Self.nextEvening()) ? "Tonight" : "Tomorrow", Self.nextEvening())
                            quickPick(Calendar.current.isDateInToday(Self.nextEvening()) ? "Tomorrow" : "Day after", Self.nextEvening(daysAhead: 1))
                            quickPick("Saturday", Self.nextSaturday())
                        }
                    }
                    DatePicker("Start", selection: $start, in: Date.now..., displayedComponents: [.date, .hourAndMinute])
                    Stepper("Block out \(Recipe.label(minutes: minutes))", value: $minutes, in: 15...480, step: 15)
                    Picker("Alert", selection: $alert) {
                        ForEach(MealPlanner.Alert.allCases) { Text($0.rawValue).tag($0) }
                    }
                }

                if let outcome { resultSection(outcome) }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .tint(Theme.accent)
            .navigationTitle("Plan to cook")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .safeAreaInset(edge: .bottom) {
                Button { Task { await save() } } label: {
                    Group {
                        if working { ProgressView().tint(.white) }
                        else { Label("Add to Calendar", systemImage: "calendar.badge.plus") }
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .disabled(working)
                .padding(.horizontal, 20).padding(.bottom, 8)
            }
        }
    }

    private func quickPick(_ title: String, _ date: Date) -> some View {
        Button { start = date } label: {
            VStack(spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(date.formatted(.dateTime.weekday(.abbreviated).hour().minute()))
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 12).padding(.vertical, 6)
            .frame(minHeight: 44)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(Theme.ink)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func resultSection(_ outcome: MealPlanner.Outcome) -> some View {
        Section {
            switch outcome {
            case .added(let date):
                Label("Added for \(date.formatted(.dateTime.weekday(.wide).month().day().hour().minute())).",
                      systemImage: "checkmark.circle.fill")
                    .foregroundStyle(Color(hex: 0x4E7F33))
                Button("Open Calendar") {
                    if let url = URL(string: "calshow://\(Int(date.timeIntervalSinceReferenceDate))") { openURL(url) }
                }
            case .denied:
                Label("First Bite needs permission to add events to your calendar.", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Theme.accent)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            case .failed(let message):
                Label(message, systemImage: "exclamationmark.triangle.fill").foregroundStyle(Theme.accent)
            }
        } footer: {
            if case .added = outcome {
                Text("The event links back to this recipe, with the ingredient list in its notes.")
            }
        }
    }

    private func save() async {
        working = true
        outcome = await MealPlanner.shared.plan(recipe, start: start, minutes: minutes, alert: alert)
        working = false
    }
}
