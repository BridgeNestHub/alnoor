//
//  IslamicContent.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import Foundation

struct IslamicContent {
    
    // MARK: - Hijri Date Utilities
    static func getHijriDate() -> HijriDateInfo {
        // Basic Hijri date calculation (simplified)
        let gregorianDate = Date()
        let calendar = Calendar(identifier: .islamicUmmAlQura)
        let components = calendar.dateComponents([.year, .month, .day], from: gregorianDate)
        
        let hijriMonths = [
            "Muharram", "Safar", "Rabi' al-Awwal", "Rabi' al-Thani",
            "Jumada al-Awwal", "Jumada al-Thani", "Rajab", "Sha'ban",
            "Ramadan", "Shawwal", "Dhu al-Qi'dah", "Dhu al-Hijjah"
        ]
        
        let monthName = hijriMonths[max(0, min((components.month ?? 1) - 1, 11))]
        
        return HijriDateInfo(
            day: "\(components.day ?? 1)",
            month: monthName,
            year: "\(components.year ?? 1445)",
            arabic: "اليوم الهجري"
        )
    }
    
    // MARK: - Daily Dhikr
    static func getDailyDhikr() -> DhikrInfo {
        let dhikrList = [
            DhikrInfo(
                arabic: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
                transliteration: "Subhan Allahi wa bihamdihi",
                translation: "Glory is to Allah and praise is to Him",
                benefit: "Whoever says this 100 times a day, his sins will be erased even if they are like the foam of the sea"
            ),
            DhikrInfo(
                arabic: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ",
                transliteration: "La ilaha illa Allah wahdahu la sharika lah",
                translation: "There is no god but Allah alone, with no partner",
                benefit: "This is the best dhikr and brings great reward"
            ),
            DhikrInfo(
                arabic: "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ",
                transliteration: "Allahumma salli 'ala Muhammad wa 'ala ali Muhammad",
                translation: "O Allah, send prayers upon Muhammad and the family of Muhammad",
                benefit: "Sending prayers upon the Prophet brings blessings and forgiveness"
            ),
            DhikrInfo(
                arabic: "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ",
                transliteration: "Astaghfiru Allah al-'Azeem",
                translation: "I seek forgiveness from Allah, the Most Great",
                benefit: "Seeking forgiveness opens doors of mercy and sustenance"
            ),
            DhikrInfo(
                arabic: "الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ",
                transliteration: "Alhamdu lillahi rabbi al-'alameen",
                translation: "All praise is due to Allah, Lord of the worlds",
                benefit: "This fills the scales of good deeds on the Day of Judgment"
            )
        ]
        
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return dhikrList[dayOfYear % dhikrList.count]
    }
    
    // MARK: - Daily Reminders
    static func getDailyReminder() -> ReminderInfo {
        let reminders = [
            ReminderInfo(
                verse: "And whoever relies upon Allah - then He is sufficient for him. Indeed, Allah will accomplish His purpose.",
                reference: "Quran 65:3"
            ),
            ReminderInfo(
                verse: "And it is He who created the heavens and earth in truth. And the day He says, 'Be,' and it is, His word is the truth.",
                reference: "Quran 6:73"
            ),
            ReminderInfo(
                verse: "So remember Me; I will remember you. And be grateful to Me and do not deny Me.",
                reference: "Quran 2:152"
            ),
            ReminderInfo(
                verse: "And whoever fears Allah - He will make for him a way out.",
                reference: "Quran 65:2"
            ),
            ReminderInfo(
                verse: "Indeed, with hardship comes ease.",
                reference: "Quran 94:6"
            ),
            ReminderInfo(
                verse: "And Allah is the best of planners.",
                reference: "Quran 8:30"
            ),
            ReminderInfo(
                verse: "And whoever trusts in Allah - then He is sufficient for him.",
                reference: "Quran 65:3"
            )
        ]
        
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return reminders[dayOfYear % reminders.count]
    }
    
    // MARK: - Prayer Benefits
    static func getPrayerBenefits() -> [BenefitInfo] {
        return [
            BenefitInfo(
                icon: "🧘‍♂️",
                title: "Spiritual Peace",
                description: "Prayer brings tranquility and connection with Allah"
            ),
            BenefitInfo(
                icon: "🕰️",
                title: "Time Management",
                description: "Five daily prayers structure your day with purpose"
            ),
            BenefitInfo(
                icon: "🤝",
                title: "Community Bond",
                description: "Congregational prayers strengthen Muslim brotherhood"
            ),
            BenefitInfo(
                icon: "💪",
                title: "Self-Discipline",
                description: "Regular worship builds character and self-control"
            )
        ]
    }
    
    // MARK: - Islamic Greeting
    static func getIslamicGreeting() -> GreetingInfo {
        return GreetingInfo(
            arabic: "السلام عليكم ورحمة الله وبركاته",
            transliteration: "Assalamu Alaikum wa Rahmatullahi wa Barakatuh",
            translation: "Peace be upon you and Allah's mercy and blessings"
        )
    }
}

// MARK: - Supporting Models
struct HijriDateInfo {
    let day: String
    let month: String
    let year: String
    let arabic: String
}

struct DhikrInfo {
    let arabic: String
    let transliteration: String
    let translation: String
    let benefit: String
}

struct ReminderInfo {
    let verse: String
    let reference: String
}

struct BenefitInfo {
    let icon: String
    let title: String
    let description: String
}

struct GreetingInfo {
    let arabic: String
    let transliteration: String
    let translation: String
}
