//
//  SettingsManager.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import Foundation
import SwiftUI

class SettingsManager: ObservableObject {
    @Published var settings = AppSettings() {
        didSet {
            saveSettings()
            applySettings()
        }
    }
    
    private let userDefaults = UserDefaults.standard
    private let settingsKey = "AppSettings"
    private let quranPreferences = UserPreferencesManager.shared
    
    init() {
        loadSettings()
        applySettings()
    }
    
    func saveSettings() {
        if let encoded = try? JSONEncoder().encode(settings) {
            userDefaults.set(encoded, forKey: settingsKey)
        }
    }
    
    private func loadSettings() {
        if let data = userDefaults.data(forKey: settingsKey),
           let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            settings = decoded
        }
    }
    
    func resetToDefaults() {
        settings = AppSettings()
        quranPreferences.resetQuranPreferences()
    }
    
    func updateLanguage(_ language: AppLanguage) {
        settings.display.language = language
    }
    
    func updateTheme(_ theme: AppTheme) {
        settings.display.theme = theme
        ThemeColors.updateTheme(theme)
        applySettings()
    }
    
    private func applySettings() {
        // Update ThemeColors first
        ThemeColors.updateTheme(settings.display.theme)
        
        // Apply system theme
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            windowScene.windows.forEach { window in
                switch settings.display.theme {
                case .light:
                    window.overrideUserInterfaceStyle = .light
                case .dark:
                    window.overrideUserInterfaceStyle = .dark
                case .sepia:
                    window.overrideUserInterfaceStyle = .light
                case .system:
                    window.overrideUserInterfaceStyle = .unspecified
                }
            }
        }
    }
}