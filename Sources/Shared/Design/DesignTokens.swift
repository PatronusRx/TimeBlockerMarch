#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif
import SwiftUI

// MARK: - Category Colors

public extension Color {
    static let work     = Color(red: 0.36, green: 0.50, blue: 0.72)
    static let personal = Color(red: 0.58, green: 0.48, blue: 0.72)
    static let health   = Color(red: 0.45, green: 0.62, blue: 0.50)
    static let learning = Color(red: 0.78, green: 0.60, blue: 0.38)
    static let social   = Color(red: 0.76, green: 0.50, blue: 0.55)
    static let rest     = Color(red: 0.42, green: 0.62, blue: 0.68)
    static let other    = Color(red: 0.58, green: 0.56, blue: 0.54)
}

// MARK: - Design System Namespace

public enum DS {

    // MARK: Font Scale

    public enum Font {
        public static let dayHeader    = SwiftUI.Font.system(size: 28, weight: .bold, design: .rounded)
        public static let sectionLabel = SwiftUI.Font.system(.title3, design: .default, weight: .semibold)
        public static let blockTitle   = SwiftUI.Font.system(.subheadline, design: .default, weight: .semibold)
        public static let blockTime    = SwiftUI.Font.system(.caption, design: .default)
        public static let hourLabel    = SwiftUI.Font.system(.caption2, design: .default)
        public static let heroNumber   = SwiftUI.Font.system(size: 52, weight: .bold, design: .rounded)
        public static let metricLabel  = SwiftUI.Font.system(.caption, design: .default, weight: .medium)
        public static let weekdayAbbr  = SwiftUI.Font.system(.caption2, design: .default, weight: .medium)
    }

    // MARK: Spacing

    public enum Spacing {
        public static let xs: CGFloat = 4
        public static let sm: CGFloat = 8
        public static let md: CGFloat = 16
        public static let lg: CGFloat = 24
        public static let xl: CGFloat = 32
    }

    // MARK: Corner Radii

    public enum Radius {
        public static let block: CGFloat     = 16
        public static let card: CGFloat      = 20
        public static let chip: CGFloat      = 6
        public static let dayButton: CGFloat = 10
    }

    // MARK: Semantic Colors

    public enum Color {
        public static let timeIndicator = SwiftUI.Color.red

        public static var blockBackground: SwiftUI.Color {
            #if os(iOS)
            SwiftUI.Color(UIColor.systemBackground)
            #elseif os(macOS)
            SwiftUI.Color(NSColor.windowBackgroundColor)
            #else
            SwiftUI.Color.black
            #endif
        }

        public static var surfaceSubtle: SwiftUI.Color {
            #if os(iOS)
            SwiftUI.Color(UIColor.secondarySystemGroupedBackground)
            #elseif os(macOS)
            SwiftUI.Color(NSColor.controlBackgroundColor)
            #else
            SwiftUI.Color.gray.opacity(0.15)
            #endif
        }

        public static let borderSubtle  = SwiftUI.Color.primary.opacity(0.06)
        public static let textPrimary   = SwiftUI.Color.primary
        public static let textSecondary = SwiftUI.Color.secondary
        public static let hourLine      = SwiftUI.Color.primary.opacity(0.07)
        public static let ringAlert     = SwiftUI.Color(red: 0.72, green: 0.28, blue: 0.28)
        public static let success       = SwiftUI.Color(red: 0.35, green: 0.65, blue: 0.45)

        public static func category(_ category: Activity.Category) -> SwiftUI.Color {
            switch category {
            case .work:     return .work
            case .personal: return .personal
            case .health:   return .health
            case .learning: return .learning
            case .social:   return .social
            case .rest:     return .rest
            case .other:    return .other
            }
        }
    }
}

// MARK: - Shadow Modifiers

private struct BlockShadowModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
    }
}

private struct ActiveBlockShadowModifier: ViewModifier {
    let color: SwiftUI.Color
    func body(content: Content) -> some View {
        content.shadow(color: color.opacity(0.18), radius: 12, x: 0, y: 4)
    }
}

private struct CardShadowModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.shadow(color: .black.opacity(0.08), radius: 12, x: 0, y: 4)
    }
}

public extension View {
    func blockShadow() -> some View {
        modifier(BlockShadowModifier())
    }

    func activeBlockShadow(color: SwiftUI.Color) -> some View {
        modifier(ActiveBlockShadowModifier(color: color))
    }

    func cardShadow() -> some View {
        modifier(CardShadowModifier())
    }
}
