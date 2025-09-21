//
//  PrayerModels.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/25/25.
//

import Foundation

// MARK: - Prayer Times Response Models
struct PrayerTimesResponse: Codable {
    let code: Int
    let status: String
    let data: PrayerData
}

struct PrayerData: Codable {
    let timings: PrayerTimings
    let date: PrayerDate
}

struct PrayerTimings: Codable {
    let Fajr: String
    let Sunrise: String
    let Dhuhr: String
    let Asr: String
    let Maghrib: String
    let Isha: String
}

struct PrayerDate: Codable {
    let hijri: HijriDate
    let gregorian: GregorianDate
}

struct HijriDate: Codable {
    let day: String
    let month: HijriMonth
    let year: String
}

struct HijriMonth: Codable {
    let en: String
}

struct GregorianDate: Codable {
    let day: String
    let weekday: GregorianWeekday
    let month: GregorianMonth
    let year: String
}

struct GregorianWeekday: Codable {
    let en: String
}

struct GregorianMonth: Codable {
    let en: String
}

// MARK: - Iqama Offsets
struct IqamaOffsets {
    static let fajr = 25
    static let dhuhr = 20
    static let asr = 20
    static let maghrib = 10
    static let isha = 15
}

// MARK: - Prayer Model
struct Prayer: Identifiable {
    let id = UUID()
    let name: String
    let time: String
    let iqamaTime: String?
    let isPrayerTime: Bool
    
    init(name: String, time: String, iqamaOffset: Int? = nil) {
        self.name = name
        self.time = time
        self.isPrayerTime = iqamaOffset != nil
        
        if let offset = iqamaOffset {
            self.iqamaTime = Prayer.calculateIqamaTime(athanTime: time, offsetMinutes: offset)
        } else {
            self.iqamaTime = nil
        }
    }
    
    static func calculateIqamaTime(athanTime: String, offsetMinutes: Int) -> String {
        guard !athanTime.isEmpty else { return "" }
        
        let components = athanTime.components(separatedBy: ":")
        guard components.count >= 2,
              let hours = Int(components[0]),
              let minutes = Int(components[1]) else {
            return athanTime
        }
        
        let totalMinutes = hours * 60 + minutes + offsetMinutes
        let iqamaHours = (totalMinutes / 60) % 24
        let iqamaMinutes = totalMinutes % 60
        
        return String(format: "%02d:%02d", iqamaHours, iqamaMinutes)
    }
}

