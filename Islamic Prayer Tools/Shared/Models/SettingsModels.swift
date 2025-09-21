//
//  SettingsModels.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import Foundation
import SwiftUI

// MARK: - App Settings
struct AppSettings: Codable, Equatable {
    var display: DisplaySettings = DisplaySettings()
    var audio: AudioSettings = AudioSettings()
    var prayer: PrayerSettings = PrayerSettings()
    var notifications: NotificationSettings = NotificationSettings()
    var content: ContentSettings = ContentSettings()
}

// MARK: - Display Settings
struct DisplaySettings: Codable, Equatable {
    var theme: AppTheme = .light
    var language: AppLanguage = .english
    var fontSize: FontSize = .medium
    var arabicFont: ArabicFont = .uthmanic
}

enum AppTheme: String, CaseIterable, Codable, Equatable {
    case light = "light"
    case dark = "dark"
    case sepia = "sepia"
    case system = "system"
    
    var displayName: String {
        switch self {
        case .light: return "Light"
        case .dark: return "Dark"
        case .sepia: return "Sepia"
        case .system: return "System"
        }
    }
}

enum AppLanguage: String, CaseIterable, Codable, Equatable {
    case english = "en"
    
    var displayName: String {
        switch self {
        case .english: return "English"
        }
    }
}

enum FontSize: String, CaseIterable, Codable, Equatable {
    case small = "small"
    case medium = "medium"
    case large = "large"
    case extraLarge = "extraLarge"
    
    var displayName: String {
        switch self {
        case .small: return "Small"
        case .medium: return "Medium"
        case .large: return "Large"
        case .extraLarge: return "Extra Large"
        }
    }
    
    var size: CGFloat {
        switch self {
        case .small: return 14
        case .medium: return 16
        case .large: return 18
        case .extraLarge: return 20
        }
    }
}

enum ArabicFont: String, CaseIterable, Codable, Equatable {
    case uthmanic = "uthmanic"
    case naskh = "naskh"
    case kufi = "kufi"
    
    var displayName: String {
        switch self {
        case .uthmanic: return "Uthmanic"
        case .naskh: return "Naskh"
        case .kufi: return "Kufi"
        }
    }
}

// MARK: - Audio Settings
struct AudioSettings: Codable, Equatable {
    var athanReciter: AthanReciter = .mishary
    var quranReciter: String = "Abdul Basit"
    var athanVolume: Double = 0.8
    var enableVibration: Bool = true
    var audioQuality: AudioQuality = .high
}

enum AthanReciter: String, CaseIterable, Codable, Equatable {
    case mishary = "mishary"
    case sudais = "sudais"
    case madinah = "madinah"
    case makkah = "makkah"
    
    var displayName: String {
        switch self {
        case .mishary: return "Mishary Rashid"
        case .sudais: return "Abdul Rahman Al-Sudais"
        case .madinah: return "Madinah"
        case .makkah: return "Makkah"
        }
    }
}

enum AudioQuality: String, CaseIterable, Codable, Equatable {
    case low = "low"
    case medium = "medium"
    case high = "high"
    
    var displayName: String {
        switch self {
        case .low: return "Low (32 kbps)"
        case .medium: return "Medium (64 kbps)"
        case .high: return "High (128 kbps)"
        }
    }
}

// MARK: - Prayer Settings
struct PrayerSettings: Codable, Equatable {
    var calculationMethod: CalculationMethod = .isna
    var madhab: Madhab = .shafi
    var notificationTiming: NotificationTiming = .atTime
}

enum CalculationMethod: String, CaseIterable, Codable, Equatable {
    case isna = "isna"
    case mwl = "mwl"
    case egypt = "egypt"
    case makkah = "makkah"
    
    var displayName: String {
        switch self {
        case .isna: return "ISNA"
        case .mwl: return "Muslim World League"
        case .egypt: return "Egyptian General Authority"
        case .makkah: return "Umm Al-Qura University"
        }
    }
}

enum Madhab: String, CaseIterable, Codable, Equatable {
    case hanafi = "hanafi"
    case shafi = "shafi"
    
    var displayName: String {
        switch self {
        case .hanafi: return "Hanafi"
        case .shafi: return "Shafi/Maliki/Hanbali"
        }
    }
}

enum NotificationTiming: String, CaseIterable, Codable, Equatable {
    case atTime = "atTime"
    case fiveMinBefore = "5min"
    case tenMinBefore = "10min"
    case fifteenMinBefore = "15min"
    
    var displayName: String {
        switch self {
        case .atTime: return "At Prayer Time"
        case .fiveMinBefore: return "5 Minutes Before"
        case .tenMinBefore: return "10 Minutes Before"
        case .fifteenMinBefore: return "15 Minutes Before"
        }
    }
}

// MARK: - Notification Settings
struct NotificationSettings: Codable, Equatable {
    var prayerNotifications: Bool = true
    var fridayHadith: Bool = true
    var islamicEvents: Bool = true
    var quietHoursEnabled: Bool = false
    var quietStartTime: Date = Calendar.current.date(from: DateComponents(hour: 22, minute: 0)) ?? Date()
    var quietEndTime: Date = Calendar.current.date(from: DateComponents(hour: 6, minute: 0)) ?? Date()
}

// MARK: - Content Settings
struct ContentSettings: Codable, Equatable {
    var preferredTranslation: PreferredTranslation = .english
    var showArabicText: Bool = true
    var showTransliteration: Bool = false
    var calendarType: CalendarType = .both
}

enum PreferredTranslation: String, CaseIterable, Codable {
    case english = "english"
    case urdu = "urdu"
    case french = "french"
    case spanish = "spanish"
    
    var displayName: String {
        switch self {
        case .english: return "English"
        case .urdu: return "Urdu"
        case .french: return "French"
        case .spanish: return "Spanish"
        }
    }
}

enum CalendarType: String, CaseIterable, Codable, Equatable {
    case hijri = "hijri"
    case gregorian = "gregorian"
    case both = "both"
    
    var displayName: String {
        switch self {
        case .hijri: return "Hijri Only"
        case .gregorian: return "Gregorian Only"
        case .both: return "Both"
        }
    }
}