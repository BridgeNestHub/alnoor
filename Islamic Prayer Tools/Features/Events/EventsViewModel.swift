//
//  EventsViewModel.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/25/25.
//

import Foundation
import SwiftUI
import Combine

class EventsViewModel: ObservableObject {
    @Published var events: [IslamicEvent] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let islamicCalendar = Calendar(identifier: .islamicUmmAlQura)
    private let gregorianCalendar = Calendar.current
    private var cancellables = Set<AnyCancellable>()
    
    func loadEvents(for date: Date) {
        isLoading = true
        events = []
        
        // Load from backend API first
        APIService.shared.fetchUpcomingEvents()
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        print("Backend events failed: \(error)")
                        // Fallback to local events
                        self?.loadLocalEvents(for: date)
                    }
                },
                receiveValue: { [weak self] backendEvents in
                    // Convert backend events to IslamicEvent format
                    let convertedEvents = backendEvents.map { event in
                        IslamicEvent(
                            id: event.id,
                            title: event.title,
                            description: event.description,
                            date: event.startDate,
                            type: self?.convertEventType(event.eventType) ?? .observance,
                            isHoliday: event.eventType == .islamicHoliday,
                            additionalInfo: "Location: \(event.location.name)"
                        )
                    }
                    
                    // Combine with local Islamic events
                    self?.loadLocalEvents(for: date, additionalEvents: convertedEvents)
                }
            )
            .store(in: &cancellables)
    }
    
    private func loadLocalEvents(for date: Date, additionalEvents: [IslamicEvent] = []) {
        // Load events from multiple sources
        let islamicEvents = getIslamicHolidays(for: date)
        let monthlyEvents = getMonthlyEvents(for: date)
        let weeklyEvents = getWeeklyEvents(for: date)
        
        events = islamicEvents + monthlyEvents + weeklyEvents + additionalEvents
        events.sort { $0.date < $1.date }
        
        isLoading = false
    }
    
    private func convertEventType(_ backendType: EventType) -> IslamicEventType {
        switch backendType {
        case .islamicHoliday, .holiday:
            return .holiday
        case .prayer:
            return .prayer
        case .communityEvent, .educational, .communityServices, .youthSports, .faithPrograms:
            return .special
        default:
            return .observance
        }
    }
    
    private func getIslamicHolidays(for date: Date) -> [IslamicEvent] {
        var holidays: [IslamicEvent] = []
        
        let islamicDay = islamicCalendar.component(.day, from: date)
        let islamicMonth = islamicCalendar.component(.month, from: date)
        
        // Major Islamic holidays
        switch (islamicMonth, islamicDay) {
        case (1, 1):
            holidays.append(IslamicEvent(
                id: "muharram-1",
                title: "Islamic New Year",
                description: "The first day of Muharram marks the beginning of the Islamic lunar year. This sacred day represents renewal, reflection, and spiritual awakening for Muslims worldwide.",
                date: date,
                type: .holiday,
                isHoliday: true,
                additionalInfo: "Muharram is one of the four sacred months in Islam. It is a time for reflection, remembrance, and spiritual purification. Many Muslims use this time to make resolutions and seek forgiveness. The month holds special significance as it was during this time that Prophet Muhammad (PBUH) and his companions migrated from Mecca to Medina."
            ))
        case (1, 10):
            holidays.append(IslamicEvent(
                id: "ashura",
                title: "Day of Ashura",
                description: "A significant day of mourning and fasting in Islam.",
                date: date,
                type: .holiday,
                isHoliday: true,
                additionalInfo: "The day when Prophet Musa (Moses) and the Israelites were saved from Pharaoh. It is recommended to fast on this day."
            ))
        case (3, 12):
            holidays.append(IslamicEvent(
                id: "mawlid",
                title: "Mawlid al-Nabi",
                description: "Celebration of the birth of Prophet Muhammad (PBUH).",
                date: date,
                type: .holiday,
                isHoliday: true,
                additionalInfo: "A day to remember and honor the life and teachings of Prophet Muhammad (peace be upon him)."
            ))
        case (7, 27):
            holidays.append(IslamicEvent(
                id: "isra-miraj",
                title: "Isra and Mi'raj",
                description: "The night journey and ascension of Prophet Muhammad (PBUH).",
                date: date,
                type: .holiday,
                isHoliday: true,
                additionalInfo: "The miraculous night journey from Mecca to Jerusalem and ascension to the heavens."
            ))
        case (9, let day) where day >= 1 && day <= 30:
            if day == 1 {
                holidays.append(IslamicEvent(
                    id: "ramadan-start",
                    title: "First Day of Ramadan",
                    description: "The beginning of the holy month of fasting, prayer, and spiritual purification. Ramadan is the ninth month of the Islamic calendar and one of the Five Pillars of Islam.",
                    date: date,
                    type: .holiday,
                    isHoliday: true,
                    additionalInfo: "During this blessed month, Muslims fast from dawn to sunset, abstaining from food, drink, and other physical needs. It's a time for increased prayer, reading the Quran, charity (Zakat), and community gathering. The month teaches self-discipline, empathy for the less fortunate, and spiritual growth."
                ))
            } else if day >= 21 && day <= 29 && day % 2 == 1 {
                holidays.append(IslamicEvent(
                    id: "laylat-qadr-\(day)",
                    title: "Laylat al-Qadr (Night of Power)",
                    description: "One of the most sacred nights in Islam, occurring during the last ten odd nights of Ramadan. This night is considered more blessed than a thousand months.",
                    date: date,
                    type: .special,
                    isHoliday: false,
                    additionalInfo: "The night when the first verses of the Quran were revealed to Prophet Muhammad (PBUH). Muslims spend this night in intensive prayer, recitation of the Quran, and seeking forgiveness. It is believed that prayers made on this night are especially accepted."
                ))
            }
        case (10, 1):
            holidays.append(IslamicEvent(
                id: "eid-fitr",
                title: "Eid al-Fitr",
                description: "Festival of Breaking the Fast - celebration after Ramadan.",
                date: date,
                type: .holiday,
                isHoliday: true,
                additionalInfo: "A joyous celebration marking the end of Ramadan with prayers, feasting, and giving to charity."
            ))
        case (12, 10):
            holidays.append(IslamicEvent(
                id: "eid-adha",
                title: "Eid al-Adha",
                description: "Festival of Sacrifice - commemorating Ibrahim's willingness to sacrifice his son.",
                date: date,
                type: .holiday,
                isHoliday: true,
                additionalInfo: "The greater of the two Eids, commemorating Prophet Ibrahim's devotion to Allah."
            ))
        case (12, 8):
            holidays.append(IslamicEvent(
                id: "arafat",
                title: "Day of Arafat",
                description: "The most important day of Hajj pilgrimage.",
                date: date,
                type: .special,
                isHoliday: false,
                additionalInfo: "Pilgrims gather at Mount Arafat for prayer and reflection. It is recommended to fast for non-pilgrims."
            ))
        default:
            break
        }
        
        return holidays
    }
    
    private func getMonthlyEvents(for date: Date) -> [IslamicEvent] {
        var events: [IslamicEvent] = []
        
        let islamicDay = islamicCalendar.component(.day, from: date)
        let _ = gregorianCalendar.component(.weekday, from: date)
        
        // Monthly recommended fasting days
        if islamicDay == 13 || islamicDay == 14 || islamicDay == 15 {
            events.append(IslamicEvent(
                id: "white-days-\(islamicDay)",
                title: "White Days Fasting",
                description: "Recommended fasting on the 13th, 14th, and 15th of each Islamic month.",
                date: date,
                type: .recommended,
                isHoliday: false,
                additionalInfo: "These are called the 'white days' because of the full moon. Fasting on these days is highly recommended."
            ))
        }
        
        // First day of Islamic month
        if islamicDay == 1 {
            let monthName = getIslamicMonthName(islamicCalendar.component(.month, from: date))
            events.append(IslamicEvent(
                id: "month-start-\(monthName)",
                title: "First Day of \(monthName)",
                description: "Beginning of the Islamic month of \(monthName).",
                date: date,
                type: .observance,
                isHoliday: false,
                additionalInfo: "The start of a new lunar month in the Islamic calendar."
            ))
        }
        
        return events
    }
    
    private func getWeeklyEvents(for date: Date) -> [IslamicEvent] {
        var events: [IslamicEvent] = []
        
        let weekday = gregorianCalendar.component(.weekday, from: date)
        
        // Friday - Jummah
        if weekday == 6 { // Friday
            events.append(IslamicEvent(
                id: "jummah-\(date.timeIntervalSince1970)",
                title: "Jummah Prayer",
                description: "The weekly congregational Friday prayer that brings the Muslim community together for worship, learning, and spiritual connection.",
                date: date,
                type: .prayer,
                isHoliday: false,
                additionalInfo: "Jummah prayer replaces the regular Dhuhr prayer on Fridays and includes a sermon (Khutbah) delivered by the Imam. It's obligatory for adult Muslim men and recommended for women. The prayer typically includes community announcements, Islamic teachings, and guidance for daily life."
            ))
        }
        
        // Monday and Thursday - Recommended fasting
        if weekday == 2 || weekday == 5 { // Monday or Thursday
            let dayName = weekday == 2 ? "Monday" : "Thursday"
            events.append(IslamicEvent(
                id: "sunnah-fast-\(weekday)-\(date.timeIntervalSince1970)",
                title: "Sunnah Fasting (\(dayName))",
                description: "Recommended fasting on \(dayName) following the Sunnah of Prophet Muhammad (PBUH).",
                date: date,
                type: .recommended,
                isHoliday: false,
                additionalInfo: "The Prophet (PBUH) used to fast on Mondays and Thursdays regularly."
            ))
        }
        
        return events
    }
    
    func hasEvents(for date: Date) -> Bool {
        let calendar = Calendar.current
        return events.contains { event in
            calendar.isDate(event.date, inSameDayAs: date)
        }
    }
    
    func getIslamicDate(for date: Date) -> String {
        let day = islamicCalendar.component(.day, from: date)
        let month = islamicCalendar.component(.month, from: date)
        let year = islamicCalendar.component(.year, from: date)
        
        let monthName = getIslamicMonthName(month)
        return "\(day) \(monthName) \(year) AH"
    }
    
    func getGregorianDate(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        return formatter.string(from: date)
    }
    
    func getCurrentMonthYear(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }
    
    func getCalendarDays(for date: Date) -> [Date] {
        let calendar = Calendar.current
        let startOfMonth = calendar.dateInterval(of: .month, for: date)?.start ?? date
        let range = calendar.range(of: .day, in: .month, for: date) ?? 1..<32
        
        var days: [Date] = []
        
        // Add days from previous month to fill the first week
        let firstWeekday = calendar.component(.weekday, from: startOfMonth)
        let daysFromPreviousMonth = firstWeekday - 1
        
        for i in (1...daysFromPreviousMonth).reversed() {
            if let previousDay = calendar.date(byAdding: .day, value: -i, to: startOfMonth) {
                days.append(previousDay)
            }
        }
        
        // Add days of current month
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: startOfMonth) {
                days.append(date)
            }
        }
        
        // Add days from next month to fill the last week
        let totalCells = 42 // 6 weeks × 7 days
        let remainingCells = totalCells - days.count
        let lastDayOfMonth = days.last ?? date
        
        for i in 1...remainingCells {
            if let nextDay = calendar.date(byAdding: .day, value: i, to: lastDayOfMonth) {
                days.append(nextDay)
            }
        }
        
        return days
    }
    
    func isInCurrentMonth(date: Date, selectedMonth: Date) -> Bool {
        let calendar = Calendar.current
        return calendar.isDate(date, equalTo: selectedMonth, toGranularity: .month)
    }
    
    private func getIslamicMonthName(_ month: Int) -> String {
        let monthNames = [
            1: "Muharram", 2: "Safar", 3: "Rabi' al-Awwal", 4: "Rabi' al-Thani",
            5: "Jumada al-Awwal", 6: "Jumada al-Thani", 7: "Rajab", 8: "Sha'ban",
            9: "Ramadan", 10: "Shawwal", 11: "Dhu al-Qi'dah", 12: "Dhu al-Hijjah"
        ]
        return monthNames[month] ?? "Unknown"
    }
}

// MARK: - Models
enum IslamicEventType: String, Codable, CaseIterable {
    case holiday = "holiday"
    case prayer = "prayer"
    case special = "special"
    case recommended = "recommended"
    case observance = "observance"
}

struct IslamicEvent: Identifiable, Codable {
    let id: String
    let title: String
    let description: String
    let date: Date
    let type: IslamicEventType
    let isHoliday: Bool
    let additionalInfo: String
    
    var iconName: String {
        switch type {
        case .holiday: return "star.fill"
        case .prayer: return "hands.sparkles.fill"
        case .special: return "moon.stars.fill"
        case .recommended: return "heart.fill"
        case .observance: return "calendar"
        }
    }
    
    var color: Color {
        switch type {
        case .holiday: return .orange
        case .prayer: return .blue
        case .special: return .purple
        case .recommended: return .green
        case .observance: return .gray
        }
    }
}


