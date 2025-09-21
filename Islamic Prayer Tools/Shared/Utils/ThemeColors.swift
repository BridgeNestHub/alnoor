import SwiftUI

struct ThemeColors {
    private static var currentTheme: AppTheme = .system
    
    static var primaryBackground: Color {
        switch currentTheme {
        case .light: return Color(.systemBackground)
        case .dark: return Color(.systemBackground)
        case .sepia: return Color(red: 0.96, green: 0.94, blue: 0.87)
        case .system: return Color(.systemBackground)
        }
    }
    
    static var secondaryBackground: Color {
        switch currentTheme {
        case .light: return Color(.secondarySystemBackground)
        case .dark: return Color(.secondarySystemBackground)
        case .sepia: return Color(red: 0.93, green: 0.90, blue: 0.82)
        case .system: return Color(.secondarySystemBackground)
        }
    }
    
    static var cardBackground: Color {
        switch currentTheme {
        case .light: return Color(.systemGray6)
        case .dark: return Color(.systemGray6)
        case .sepia: return Color(red: 0.90, green: 0.87, blue: 0.78)
        case .system: return Color(.systemGray6)
        }
    }
    
    static var primaryText: Color {
        switch currentTheme {
        case .light: return Color(.label)
        case .dark: return Color(.label)
        case .sepia: return Color(red: 0.25, green: 0.20, blue: 0.15)
        case .system: return Color(.label)
        }
    }
    
    static var secondaryText: Color {
        switch currentTheme {
        case .light: return Color(.secondaryLabel)
        case .dark: return Color(.secondaryLabel)
        case .sepia: return Color(red: 0.45, green: 0.40, blue: 0.35)
        case .system: return Color(.secondaryLabel)
        }
    }
    
    static var tertiaryText: Color {
        switch currentTheme {
        case .light: return Color(.tertiaryLabel)
        case .dark: return Color(.tertiaryLabel)
        case .sepia: return Color(red: 0.60, green: 0.55, blue: 0.50)
        case .system: return Color(.tertiaryLabel)
        }
    }
    
    static let accent = Color.blue
    static let success = Color.green
    static let warning = Color.orange
    static let error = Color.red
    
    static var adaptiveGradient: LinearGradient {
        switch currentTheme {
        case .light:
            return LinearGradient(
                colors: [
                    Color(.systemBackground),
                    Color(.secondarySystemBackground)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .dark:
            return LinearGradient(
                colors: [
                    Color(.systemBackground),
                    Color(.secondarySystemBackground)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .sepia:
            return LinearGradient(
                colors: [
                    Color(red: 0.96, green: 0.94, blue: 0.87),
                    Color(red: 0.93, green: 0.90, blue: 0.82)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .system:
            return LinearGradient(
                colors: [
                    Color(.systemBackground),
                    Color(.secondarySystemBackground)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    static func updateTheme(_ theme: AppTheme) {
        currentTheme = theme
        // Force UI refresh by posting notification
        NotificationCenter.default.post(name: NSNotification.Name("ThemeDidChange"), object: nil)
    }
}