//
//  PrayerTimeCalculator.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/25/25.
//

import Foundation

struct PrayerTimeCalculator {
    static func getCurrentPrayer(from timings: PrayerTimings, for date: Date = Date()) -> String? {
        let calendar = Calendar.current
        let isToday = calendar.isDate(date, inSameDayAs: Date())
        
        let referenceTime: String
        if isToday {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            referenceTime = formatter.string(from: Date())
        } else {
            // For non-today dates, return nil as there's no "current" prayer
            return nil
        }
        
        let prayerTimes = [
            ("Fajr", timings.Fajr),
            ("Dhuhr", timings.Dhuhr),
            ("Asr", timings.Asr),
            ("Maghrib", timings.Maghrib),
            ("Isha", timings.Isha)
        ]
        
        for (name, time) in prayerTimes {
            if referenceTime >= time {
                return name
            }
        }
        
        return "Isha" // After Isha, before Fajr
    }
    
    static func getNextPrayer(from timings: PrayerTimings, for date: Date = Date()) -> (name: String, time: String)? {
        let calendar = Calendar.current
        let isToday = calendar.isDate(date, inSameDayAs: Date())
        
        // Only show "next prayer" concept for today
        guard isToday else { return nil }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let currentTime = formatter.string(from: Date())
        
        let prayerTimes = [
            ("Fajr", cleanTime(timings.Fajr)),
            ("Dhuhr", cleanTime(timings.Dhuhr)),
            ("Asr", cleanTime(timings.Asr)),
            ("Maghrib", cleanTime(timings.Maghrib)),
            ("Isha", cleanTime(timings.Isha))
        ]
        
        for (name, time) in prayerTimes {
            if currentTime < time {
                return (name, time)
            }
        }
        
        return ("Fajr", cleanTime(timings.Fajr)) // Next day Fajr
    }
    
    private static func cleanTime(_ time: String) -> String {
        // Remove timezone and extra info, keep only HH:mm
        let components = time.components(separatedBy: " ")
        return components.first ?? time
    }
    
    static func timeUntilNextPrayer(from timings: PrayerTimings, for date: Date = Date()) -> String {
        let calendar = Calendar.current
        let isToday = calendar.isDate(date, inSameDayAs: Date())
        
        // Only show countdown for today
        guard isToday else { return "" }
        
        guard let nextPrayer = getNextPrayer(from: timings, for: date) else { return "" }
        
        let now = Date()
        
        // Create date components for next prayer time
        let timeComponents = nextPrayer.time.components(separatedBy: ":")
        guard timeComponents.count >= 2,
              let hours = Int(timeComponents[0]),
              let minutes = Int(timeComponents[1]) else {
            return ""
        }
        
        var dateComponents = calendar.dateComponents([.year, .month, .day], from: now)
        dateComponents.hour = hours
        dateComponents.minute = minutes
        dateComponents.second = 0
        
        guard var nextPrayerDate = calendar.date(from: dateComponents) else { return "" }
        
        // If the prayer time has passed today, it's tomorrow's Fajr
        if nextPrayerDate <= now {
            nextPrayerDate = calendar.date(byAdding: .day, value: 1, to: nextPrayerDate) ?? nextPrayerDate
        }
        
        let interval = nextPrayerDate.timeIntervalSince(now)
        let remainingHours = Int(interval) / 3600
        let remainingMinutes = Int(interval) % 3600 / 60
        
        if remainingHours > 0 {
            return "\(remainingHours)h \(remainingMinutes)m"
        } else if remainingMinutes > 0 {
            return "\(remainingMinutes)m"
        } else {
            return "Now"
        }
    }
    
    // Convenience methods for backward compatibility
    static func getCurrentPrayer(from timings: PrayerTimings) -> String? {
        return getCurrentPrayer(from: timings, for: Date())
    }
    
    static func getNextPrayer(from timings: PrayerTimings) -> (name: String, time: String)? {
        return getNextPrayer(from: timings, for: Date())
    }
    
    static func timeUntilNextPrayer(from timings: PrayerTimings) -> String {
        return timeUntilNextPrayer(from: timings, for: Date())
    }
    
    static func convertTo12HourFormat(_ time24: String) -> String {
        guard !time24.isEmpty else { return "--:--" }
        
        let components = time24.components(separatedBy: ":")
        guard components.count >= 2,
              let hours = Int(components[0]),
              let minutes = Int(components[1]) else {
            return time24
        }
        
        let period = hours >= 12 ? "PM" : "AM"
        let hours12 = hours == 0 ? 12 : (hours > 12 ? hours - 12 : hours)
        
        return String(format: "%d:%02d %@", hours12, minutes, period)
    }
}
