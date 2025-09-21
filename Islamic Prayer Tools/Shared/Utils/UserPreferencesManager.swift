//
//  UserPreferencesManager.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import Foundation
import SwiftUI

class UserPreferencesManager: ObservableObject {
    static let shared = UserPreferencesManager()
    
    private let userDefaults = UserDefaults.standard
    
    // MARK: - Quran Preferences
    @Published var selectedReciter: Reciter? {
        didSet { saveReciterPreference() }
    }
    
    @Published var selectedTranslations: [Translation] = [] {
        didSet { saveTranslationPreferences() }
    }
    
    @Published var primaryTranslation: Translation = Translation.defaultTranslation {
        didSet { savePrimaryTranslation() }
    }
    
    @Published var displayMode: QuranViewModel.DisplayMode = .continuous {
        didSet { saveDisplayMode() }
    }
    
    @Published var fontSize: CGFloat = 24 {
        didSet { saveFontSize() }
    }
    
    @Published var showTranslation: Bool = false {
        didSet { saveShowTranslation() }
    }
    
    @Published var autoPlayEnabled: Bool = true {
        didSet { saveAutoPlay() }
    }
    
    @Published var playbackSpeed: Float = 1.0 {
        didSet { savePlaybackSpeed() }
    }
    
    @Published var isDarkMode: Bool = false {
        didSet { saveDarkMode() }
    }
    
    private init() {
        loadAllPreferences()
    }
    
    // MARK: - Load All Preferences
    private func loadAllPreferences() {
        loadReciterPreference()
        loadTranslationPreferences()
        loadPrimaryTranslation()
        loadDisplayMode()
        loadFontSize()
        loadShowTranslation()
        loadAutoPlay()
        loadPlaybackSpeed()
        loadDarkMode()
    }
    
    // MARK: - Reciter Preferences
    private func saveReciterPreference() {
        if let reciter = selectedReciter,
           let data = try? JSONEncoder().encode(reciter) {
            userDefaults.set(data, forKey: "selectedReciter")
        }
    }
    
    private func loadReciterPreference() {
        if let data = userDefaults.data(forKey: "selectedReciter"),
           let reciter = try? JSONDecoder().decode(Reciter.self, from: data) {
            selectedReciter = reciter
        }
    }
    
    // MARK: - Translation Preferences
    private func saveTranslationPreferences() {
        if let data = try? JSONEncoder().encode(selectedTranslations) {
            userDefaults.set(data, forKey: "selectedTranslations")
        }
    }
    
    private func loadTranslationPreferences() {
        if let data = userDefaults.data(forKey: "selectedTranslations"),
           let translations = try? JSONDecoder().decode([Translation].self, from: data) {
            selectedTranslations = translations
        } else {
            selectedTranslations = [Translation.defaultTranslation]
        }
    }
    
    private func savePrimaryTranslation() {
        if let data = try? JSONEncoder().encode(primaryTranslation) {
            userDefaults.set(data, forKey: "primaryTranslation")
        }
    }
    
    private func loadPrimaryTranslation() {
        if let data = userDefaults.data(forKey: "primaryTranslation"),
           let translation = try? JSONDecoder().decode(Translation.self, from: data) {
            primaryTranslation = translation
        }
    }
    
    // MARK: - Display Preferences
    private func saveDisplayMode() {
        userDefaults.set(displayMode.rawValue, forKey: "displayMode")
    }
    
    private func loadDisplayMode() {
        let modeString = userDefaults.string(forKey: "displayMode") ?? QuranViewModel.DisplayMode.continuous.rawValue
        displayMode = QuranViewModel.DisplayMode(rawValue: modeString) ?? .continuous
    }
    
    private func saveFontSize() {
        userDefaults.set(fontSize, forKey: "fontSize")
    }
    
    private func loadFontSize() {
        let savedSize = userDefaults.double(forKey: "fontSize")
        fontSize = savedSize > 0 ? CGFloat(savedSize) : 24
    }
    
    private func saveShowTranslation() {
        userDefaults.set(showTranslation, forKey: "showTranslation")
    }
    
    private func loadShowTranslation() {
        showTranslation = userDefaults.bool(forKey: "showTranslation")
    }
    
    // MARK: - Audio Preferences
    private func saveAutoPlay() {
        userDefaults.set(autoPlayEnabled, forKey: "autoPlayEnabled")
    }
    
    private func loadAutoPlay() {
        autoPlayEnabled = userDefaults.object(forKey: "autoPlayEnabled") as? Bool ?? true
    }
    
    private func savePlaybackSpeed() {
        userDefaults.set(playbackSpeed, forKey: "playbackSpeed")
    }
    
    private func loadPlaybackSpeed() {
        let savedSpeed = userDefaults.float(forKey: "playbackSpeed")
        playbackSpeed = savedSpeed > 0 ? savedSpeed : 1.0
    }
    
    private func saveDarkMode() {
        userDefaults.set(isDarkMode, forKey: "isDarkMode")
    }
    
    private func loadDarkMode() {
        isDarkMode = userDefaults.bool(forKey: "isDarkMode")
    }
    
    // MARK: - Reset Methods
    func resetQuranPreferences() {
        selectedReciter = nil
        selectedTranslations = [Translation.defaultTranslation]
        primaryTranslation = Translation.defaultTranslation
        displayMode = .continuous
        fontSize = 24
        showTranslation = false
        autoPlayEnabled = true
        playbackSpeed = 1.0
        isDarkMode = false
    }
    
    func resetAllPreferences() {
        resetQuranPreferences()
        // Clear all UserDefaults keys
        let keys = ["selectedReciter", "selectedTranslations", "primaryTranslation", 
                   "displayMode", "fontSize", "showTranslation", "autoPlayEnabled", 
                   "playbackSpeed", "isDarkMode"]
        keys.forEach { userDefaults.removeObject(forKey: $0) }
    }
}