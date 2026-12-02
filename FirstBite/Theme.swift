import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}

extension Color {
    /// A color that switches between a light and dark value with the system appearance.
    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }

    init(hex: UInt32) { self.init(UIColor(hex: hex)) }
}

enum Theme {
    static let background = Color.dynamic(light: 0xF8EBD0, dark: 0x1C1813)
    static let card = Color.dynamic(light: 0xFFFAF0, dark: 0x2A241C)
    static let ink = Color.dynamic(light: 0x2B2418, dark: 0xF3E9D6)
    static let muted = Color.dynamic(light: 0x6E5F45, dark: 0xBCAD8E)
    static let accent = Color.dynamic(light: 0xC9531C, dark: 0xF08A50)
    static let mustard = Color.dynamic(light: 0xF2C14E, dark: 0xD9A934)
    static let divider = Color.dynamic(light: 0xE6D6B4, dark: 0x3A3226)
}

extension Font {
    static func serif(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .serif).weight(weight)
    }
}
