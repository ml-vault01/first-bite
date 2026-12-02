import WidgetKit
import SwiftUI

struct DishEntry: TimelineEntry {
    let date: Date
    let dish: WidgetDish
}

/// Picks a new dish each day and refreshes at midnight.
struct DishProvider: TimelineProvider {
    func placeholder(in context: Context) -> DishEntry {
        DishEntry(date: .now, dish: WidgetDish.all[0])
    }

    func getSnapshot(in context: Context, completion: @escaping (DishEntry) -> Void) {
        completion(DishEntry(date: .now, dish: WidgetDish.dish(for: .now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DishEntry>) -> Void) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let entries = (0..<7).map { offset -> DishEntry in
            let day = calendar.date(byAdding: .day, value: offset, to: today)!
            return DishEntry(date: offset == 0 ? .now : day, dish: WidgetDish.dish(for: day))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

extension WidgetDish {
    static func dish(for date: Date) -> WidgetDish {
        let days = Calendar.current.dateComponents([.day], from: Date(timeIntervalSinceReferenceDate: 0),
                                                   to: Calendar.current.startOfDay(for: date)).day ?? 0
        return all[abs(days) % all.count]
    }
}

private extension Color {
    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { trait in
            let hex = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}

struct DishWidgetView: View {
    let entry: DishEntry

    private let cream = Color.dynamic(light: 0xF8EBD0, dark: 0x1C1813)
    private let ink = Color.dynamic(light: 0x2B2418, dark: 0xF3E9D6)
    private let muted = Color.dynamic(light: 0x6E5F45, dark: 0xBCAD8E)
    private let accent = Color.dynamic(light: 0xC9531C, dark: 0xF08A50)

    var body: some View {
        let dish = entry.dish
        HStack(spacing: 0) {
            Color(UIColor(red: CGFloat((dish.tint >> 16) & 0xFF) / 255, green: CGFloat((dish.tint >> 8) & 0xFF) / 255,
                          blue: CGFloat(dish.tint & 0xFF) / 255, alpha: 1))
                .frame(width: 150)
                .overlay(Image("dish-\(dish.id)").resizable().scaledToFill())
                .clipped()
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 5) {
                Text("DISH OF THE DAY")
                    .font(.system(size: 10, weight: .bold)).tracking(1.2)
                    .foregroundStyle(accent)
                Text(dish.name)
                    .font(.system(.title3, design: .serif).weight(.semibold))
                    .foregroundStyle(ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                Text("\(dish.flag) \(dish.cuisine)")
                    .font(.footnote.weight(.medium)).foregroundStyle(muted)
                Text("\(dish.minutes) min · \(String(repeating: "$", count: dish.cost))")
                    .font(.footnote).foregroundStyle(muted)
                Spacer(minLength: 0)
                Text("Start cooking")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Color(red: 0.79, green: 0.33, blue: 0.11), in: Capsule())
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .widgetURL(URL(string: "firstbite://recipe/\(dish.id)"))
        .containerBackground(for: .widget) { cream }
    }
}

struct FirstBiteDishWidget: Widget {
    let kind = "FirstBiteDishWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DishProvider()) { entry in
            DishWidgetView(entry: entry)
        }
        .configurationDisplayName("Dish of the day")
        .description("A new dish from around the world every day. Tap to start cooking.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

@main
struct FirstBiteWidgetBundle: WidgetBundle {
    var body: some Widget {
        FirstBiteDishWidget()
    }
}
