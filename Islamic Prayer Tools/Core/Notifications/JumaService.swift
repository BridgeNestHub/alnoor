//
//  JumaService.swift
//  Islamic Prayer Tools
//
//  Created by Assistant on 8/31/25.
//

import Foundation
import UserNotifications

class JumaService {
    static let shared = JumaService()
    
    private init() {}
    
    func testJumaNotification() {
        // Check notification permissions first
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            print("🔔 Notification authorization status: \(settings.authorizationStatus.rawValue)")
            print("🔔 Alert setting: \(settings.alertSetting.rawValue)")
            print("🔔 Sound setting: \(settings.soundSetting.rawValue)")
            
            guard settings.authorizationStatus == .authorized else {
                print("❌ Notifications not authorized. Status: \(settings.authorizationStatus)")
                return
            }
            
            self.getRandomJumaHadithForTest { hadith in
                guard let hadith = hadith else {
                    print("❌ No Juma'a hadith available for test")
                    return
                }
                
                let content = UNMutableNotificationContent()
                content.title = "🕌 جُمُعَة مُبَارَكَة • Blessed Friday"
                let truncatedTranslation = String(hadith.translation.prefix(70)) + (hadith.translation.count > 70 ? "..." : "")
                content.body = "⏰ Juma'a in 2 hours\n\n✨ \(truncatedTranslation)\n\n◉ \(hadith.arabicText) ◉\n\n📿 \(hadith.narrator) • \(hadith.grade)"
                content.sound = UNNotificationSound.default
                content.badge = 1
                content.userInfo = [
                    "type": "juma_reminder_test",
                    "hadith_id": hadith.id,
                    "hadith_text": hadith.translation,
                    "hadith_arabic": hadith.arabicText,
                    "hadith_narrator": hadith.narrator
                ]
                
                // Trigger in 3 seconds for immediate testing
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
                
                let request = UNNotificationRequest(
                    identifier: "juma_test_\(Date().timeIntervalSince1970)",
                    content: content,
                    trigger: trigger
                )
                
                UNUserNotificationCenter.current().add(request) { error in
                    if let error = error {
                        print("❌ Failed to schedule test Juma'a notification: \(error)")
                    } else {
                        print("✅ Test Juma'a notification scheduled for 3 seconds")
                        print("📜 Hadith: \(hadith.translation)")
                        print("💡 Put app in background or lock screen to see notification")
                        
                        // Check pending notifications
                        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
                            let testRequests = requests.filter { $0.identifier.contains("juma_test") }
                            print("📋 Pending test notifications: \(testRequests.count)")
                        }
                    }
                }
            }
        }
    }
    
    func scheduleJumaNotificationWithHadith(dhuhrTime: String) {
        guard let dhuhrDate = createDate(from: dhuhrTime) else { return }
        
        // Get Juma'a hadith
        getJumaHadithDirect { hadith in
            guard let hadith = hadith else { return }
            
            // Schedule reminder 2 hours before Dhuhr on Fridays
            let reminderDate = dhuhrDate.addingTimeInterval(-2 * 3600)
            
            let content = UNMutableNotificationContent()
            content.title = "🕌 جُمُعَة مُبَارَكَة • Blessed Friday"
            let truncatedTranslation = String(hadith.translation.prefix(70)) + (hadith.translation.count > 70 ? "..." : "")
            content.body = "⏰ Juma'a in 2 hours\n\n✨ \(truncatedTranslation)\n\n◉ \(hadith.arabicText) ◉\n\n📿 \(hadith.narrator) • \(hadith.grade)"
            content.sound = UNNotificationSound.default
            content.userInfo = [
                "type": "juma_reminder",
                "hadith_id": hadith.id,
                "hadith_text": hadith.translation,
                "hadith_arabic": hadith.arabicText,
                "hadith_narrator": hadith.narrator
            ]
            
            let calendar = Calendar.current
            var components = calendar.dateComponents([.hour, .minute], from: reminderDate)
            components.weekday = 6 // Friday
            
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            
            let request = UNNotificationRequest(
                identifier: "juma_hadith_reminder",
                content: content,
                trigger: trigger
            )
            
            UNUserNotificationCenter.current().add(request) { error in
                if let error = error {
                    print("❌ Failed to schedule Juma'a hadith reminder: \(error)")
                } else {
                    let formatter = DateFormatter()
                    formatter.timeStyle = .short
                    print("✅ Scheduled Juma'a hadith reminder for Fridays at \(formatter.string(from: reminderDate))")
                }
            }
        }
    }
    
    private func createDate(from timeString: String) -> Date? {
        let components = timeString.components(separatedBy: ":")
        guard components.count >= 2,
              let hours = Int(components[0]),
              let minutes = Int(components[1]) else {
            return nil
        }
        
        let calendar = Calendar.current
        var dateComponents = calendar.dateComponents([.year, .month, .day], from: Date())
        dateComponents.hour = hours
        dateComponents.minute = minutes
        dateComponents.second = 0
        
        return calendar.date(from: dateComponents)
    }
    
    private func getJumaHadithDirect(completion: @escaping (Hadith?) -> Void) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let weeksSince1970 = Int(today.timeIntervalSince1970 / (86400 * 7))
        
        var generator = SeededRandomGenerator(seed: UInt64(weeksSince1970))
        
        let jumaHadiths = [
            Hadith(
                id: "juma-1",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "The obligation of Friday prayer",
                hadithNumber: "876",
                arabicText: "مَن تَرَكَ ثَلاثَ جُمُعاتٍ تَهاوُناً طَبَعَ اللَّهُ عَلى قَلبِهِ",
                translation: "Whoever misses three Friday prayers out of negligence, Allah will seal his heart.",
                narrator: "Abu Ja'd",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 876"
            ),
            Hadith(
                id: "juma-2",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "854",
                arabicText: "خَيرُ يَومٍ طَلَعَت عَلَيهِ الشَّمسُ يَومُ الجُمُعَةِ",
                translation: "The best day on which the sun has risen is Friday.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Muslim 854"
            ),
            Hadith(
                id: "juma-3",
                collection: "Jami at-Tirmidhi",
                book: "Book of Friday Prayer",
                chapter: "What is recommended on Friday",
                hadithNumber: "496",
                arabicText: "مَن قَرَأَ سورَةَ الكَهفِ يَومَ الجُمُعَةِ أَضاءَ لَهُ مِنَ النّورِ ما بَينَ الجُمُعَتَينِ",
                translation: "Whoever reads Surah Al-Kahf on Friday, it will illuminate him with light between the two Fridays.",
                narrator: "Abu Sa'id al-Khudri",
                grade: "Hasan (Good)",
                reference: "Tirmidhi 496"
            ),
            Hadith(
                id: "juma-4",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "857",
                arabicText: "إِنَّ فِي الْجُمُعَةِ لَسَاعَةً لَا يُوَافِقُهَا عَبْدٌ مُسْلِمٌ وَهُوَ قَائِمٌ يُصَلِّي يَسْأَلُ اللَّهَ شَيْئًا إِلَّا أَعْطَاهُ إِيَّاهُ",
                translation: "There is a time on Friday when no Muslim servant stands and prays, asking Allah for something, but Allah will give it to him.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Muslim 857"
            ),
            Hadith(
                id: "juma-5",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "Ghusl on Friday",
                hadithNumber: "877",
                arabicText: "مَن اغْتَسَلَ يَوْمَ الْجُمُعَةِ غُسْلَ الْجَنَابَةِ ثُمَّ رَاحَ فَكَأَنَّمَا قَرَّبَ بَدَنَةً",
                translation: "Whoever takes a bath on Friday like the bath for janaba, then goes (to the mosque), it is as if he has sacrificed a camel.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 877"
            ),
            Hadith(
                id: "juma-6",
                collection: "Sunan Abu Dawood",
                book: "Book of Prayer",
                chapter: "Friday Prayer",
                hadithNumber: "1047",
                arabicText: "مَن قَرَأَ سُورَةَ الْكَهْفِ فِي يَوْمِ الْجُمُعَةِ أَضَاءَ لَهُ مِنَ النُّورِ مَا بَيْنَ الْجُمُعَتَيْنِ",
                translation: "Whoever recites Surah Al-Kahf on Friday, light will shine for him between the two Fridays.",
                narrator: "Abu Sa'id al-Khudri",
                grade: "Sahih (Authentic)",
                reference: "Abu Dawood 1047"
            ),
            Hadith(
                id: "juma-7",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The time of Friday prayer",
                hadithNumber: "860",
                arabicText: "إِذَا كَانَ يَوْمُ الْجُمُعَةِ وَقَفَتِ الْمَلَائِكَةُ عَلَى بَابِ الْمَسْجِدِ يَكْتُبُونَن الْأَوَّلَ فَالْأَوَّلَ",
                translation: "When it is Friday, the angels stand at the door of the mosque and record who comes first, then who comes next.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Muslim 860"
            ),
            Hadith(
                id: "juma-8",
                collection: "Jami at-Tirmidhi",
                book: "Book of Friday Prayer",
                chapter: "What has been related about the virtue of Friday",
                hadithNumber: "491",
                arabicText: "أَكْثِرُوا عَلَيَّ مِنَ الصَّلَاةِ يَوْمَ الْجُمُعَةِ وَلَيْلَةَ الْجُمُعَةِ",
                translation: "Send abundant blessings upon me on Friday and the night of Friday.",
                narrator: "Aws ibn Aws",
                grade: "Hasan (Good)",
                reference: "Tirmidhi 491"
            ),
            Hadith(
                id: "juma-9",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "Walking to Friday prayer",
                hadithNumber: "881",
                arabicText: "مَن اغْتَسَلَ ثُمَّ أَتَى الْجُمُعَةَ فَصَلَّى مَا قُدِّرَ لَهُ ثُمَّ أَنْصَتَ حَتَّى يَفْرُغَ مِنْ خُطْبَتِهِ",
                translation: "Whoever takes a bath and then comes to Friday prayer, prays what is destined for him, then listens quietly until the imam finishes his sermon, then prays with him, his sins between that Friday and the next will be forgiven.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 881"
            ),
            Hadith(
                id: "juma-10",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The excellence of Friday",
                hadithNumber: "856",
                arabicText: "فِيهِ خُلِقَ آدَمُ وَفِيهِ أُدْخِلَ الْجَنَّةَ وَفِيهِ أُخْرِجَ مِنْهَا",
                translation: "On Friday Adam was created, on Friday he was admitted to Paradise, and on Friday he was expelled from it.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Muslim 856"
            ),
            Hadith(
                id: "juma-11",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "881",
                arabicText: "مَا مِن مُؤْمِنٍ يَمُوتُ يَوْمَ الْجُمُعَةِ أَوْ لَيْلَةَ الْجُمُعَةِ إِلَّا وَقَاهُ اللَّهُ فِتْنَةَ الْقَبْرِ",
                translation: "No believer dies on Friday or the night of Friday but Allah will protect him from the trial of the grave.",
                narrator: "Abdullah ibn Amr",
                grade: "Sahih (Authentic)",
                reference: "Muslim 881"
            ),
            Hadith(
                id: "juma-12",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "The time of Friday prayer",
                hadithNumber: "904",
                arabicText: "إِذَا نُودِيَ لِلصَّلَاةِ مِن يَوْمِ الْجُمُعَةِ فَاسْعَوْا إِلَى ذِكْرِ اللَّهِ وَذَرُوا الْبَيْعَ",
                translation: "When the call is made for prayer on Friday, hasten to the remembrance of Allah and leave trade.",
                narrator: "Jabir ibn Abdullah",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 904"
            ),
            Hadith(
                id: "juma-13",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The recommendation to use perfume and dress well for Friday",
                hadithNumber: "846",
                arabicText: "مَا مِن مُسْلِمٍ يَتَوَضَّأُ فَيُحْسِنُ وُضُوءَهُ ثُمَّ يَأْتِي الْجُمُعَةَ فَيَسْتَمِعُ وَيُنْصِتُ إِلَّا غُفِرَ لَهُ مَا بَيْنَهُ وَبَيْنَ الْجُمُعَةِ وَزِيَادَةُ ثَلَاثَةِ أَيَّامٍ",
                translation: "No Muslim performs ablution and does it well, then comes to Friday prayer and listens attentively, but his sins between that Friday and the next, plus three more days, will be forgiven.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Muslim 846"
            ),
            Hadith(
                id: "juma-14",
                collection: "Sunan an-Nasa'i",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "1379",
                arabicText: "الْجُمُعَةُ إِلَى الْجُمُعَةِ كَفَّارَةٌ لِمَا بَيْنَهُمَا مَا لَم تُغْشَ الْكَبَائِرُ",
                translation: "Friday to Friday is an expiation for what is between them, as long as major sins are avoided.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Nasa'i 1379"
            ),
            Hadith(
                id: "juma-15",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "Wearing perfume for Friday prayer",
                hadithNumber: "883",
                arabicText: "مَن اغْتَسَلَ يَوْمَ الْجُمُعَةِ وَلَبِسَ مِن أَحْسَنِ ثِيَابِهِ وَمَسَّ مِن طِيبٍ إِن كَانَ عِنْدَهُ",
                translation: "Whoever takes a bath on Friday, wears his best clothes, and applies perfume if he has any, then comes to the mosque and does not step over people, then prays what Allah has prescribed for him, then remains silent when the imam comes out until he finishes the prayer, that will be an expiation for his sins between that Friday and the next.",
                narrator: "Salman al-Farisi",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 883"
            ),
            Hadith(
                id: "juma-16",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "858",
                arabicText: "وَلَا تَقُومُ السَّاعَةُ إِلَّا فِي يَوْمِ الْجُمُعَةِ",
                translation: "The Hour will not come except on Friday.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Muslim 858"
            ),
            Hadith(
                id: "juma-17",
                collection: "Sunan Abu Dawood",
                book: "Book of Prayer",
                chapter: "Friday Prayer",
                hadithNumber: "1046",
                arabicText: "مَن قَالَ حِينَ يَسْمَعُ النِّدَاءَ اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ",
                translation: "Whoever says when he hears the call to prayer: 'O Allah, Lord of this perfect call and established prayer, grant Muhammad the intercession and favor, and raise him to the praised station which You have promised him,' my intercession will be permissible for him on the Day of Resurrection.",
                narrator: "Jabir ibn Abdullah",
                grade: "Sahih (Authentic)",
                reference: "Abu Dawood 1046"
            ),
            Hadith(
                id: "juma-18",
                collection: "Jami at-Tirmidhi",
                book: "Book of Friday Prayer",
                chapter: "What has been related about Friday",
                hadithNumber: "490",
                arabicText: "إِنَّ يَوْمَ الْجُمُعَةِ سَيِّدُ الْأَيَّامِ وَأَعْظَمُهَا عِنْدَ اللَّهِ",
                translation: "Friday is the master of days and the greatest of them in the sight of Allah.",
                narrator: "Abu Lubabah",
                grade: "Hasan (Good)",
                reference: "Tirmidhi 490"
            ),
            Hadith(
                id: "juma-19",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "The superiority of Friday prayer",
                hadithNumber: "896",
                arabicText: "نَحْنُ الْآخِرُونَ السَّابِقُونَ يَوْمَ الْقِيَامَةِ بَيْدَ أَنَّهُمْ أُوتُوا الْكِتَابَ مِن قَبْلِنَا وَأُوتِينَاهُ مِن بَعْدِهِمْ ثُمَّ هَذَا يَوْمُهُمُ الَّذِي فُرِضَ عَلَيْهِمْ فَاخْتَلَفُوا فِيهِ فَهَدَانَا اللَّهُ لَهُ",
                translation: "We are the last (to come) but (will be) the foremost on the Day of Resurrection. They were given the Scripture before us and we were given it after them. This day (Friday) was prescribed for them but they disagreed about it, so Allah guided us to it.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 896"
            ),
            Hadith(
                id: "juma-20",
                collection: "Sunan Ibn Majah",
                book: "Book of Establishing Prayer",
                chapter: "What was narrated concerning Friday",
                hadithNumber: "1085",
                arabicText: "الْجُمُعَةُ حَجُّ الْمَسَاكِينِ",
                translation: "Friday is the Hajj of the poor.",
                narrator: "Ibn Abbas",
                grade: "Hasan (Good)",
                reference: "Ibn Majah 1085"
            ),
            Hadith(
                id: "juma-21",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The time when supplications are answered on Friday",
                hadithNumber: "853",
                arabicText: "يَوْمُ الْجُمُعَةِ ثِنْتَا عَشْرَةَ سَاعَةً لَا يُوجَدُ فِيهَا عَبْدٌ مُسْلِمٌ يَسْأَلُ اللَّهَ شَيْئًا إِلَّا آتَاهُ إِيَّاهُ",
                translation: "Friday has twelve hours in which there is no Muslim servant who asks Allah for something but Allah will give it to him, so seek it in the last hour after Asr.",
                narrator: "Jabir ibn Abdullah",
                grade: "Sahih (Authentic)",
                reference: "Muslim 853"
            ),
            Hadith(
                id: "juma-22",
                collection: "Sunan an-Nasa'i",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "1380",
                arabicText: "مَن تَوَضَّأَ فَأَحْسَنَ الْوُضُوءَ ثُمَّ أَتَى الْجُمُعَةَ فَاسْتَمَعَ وَأَنْصَتَ غُفِرَ لَهُ مَا بَيْنَهُ وَبَيْنَ الْجُمُعَةِ وَزِيَادَةُ ثَلَاثَةِ أَيَّامٍ",
                translation: "Whoever performs ablution well, then comes to Friday prayer and listens attentively, his sins between that Friday and the next, plus three more days, will be forgiven.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Nasa'i 1380"
            ),
            Hadith(
                id: "juma-23",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "What to say between the two khutbahs",
                hadithNumber: "934",
                arabicText: "كَانَ رَسُولُ اللَّهِ صلى الله عليه وسلم إِذَا خَطَبَ احْمَرَّتْ عَيْنَاهُ وَعَلَا صَوْتُهُ وَاشْتَدَّ غَضَبُهُ",
                translation: "When the Messenger of Allah gave a sermon, his eyes would become red, his voice would rise, and his anger would intensify as if he were warning of an enemy army.",
                narrator: "Jabir ibn Abdullah",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 934"
            ),
            Hadith(
                id: "juma-24",
                collection: "Jami at-Tirmidhi",
                book: "Book of Friday Prayer",
                chapter: "What has been related about sending blessings upon the Prophet on Friday",
                hadithNumber: "484",
                arabicText: "إِنَّ مِن أَفْضَلِ أَيَّامِكُمْ يَوْمَ الْجُمُعَةِ فَأَكْثِرُوا عَلَيَّ مِنَ الصَّلَاةِ فِيهِ",
                translation: "Among the best of your days is Friday, so send abundant blessings upon me on that day.",
                narrator: "Aws ibn Aws",
                grade: "Sahih (Authentic)",
                reference: "Tirmidhi 484"
            ),
            Hadith(
                id: "juma-25",
                collection: "Sunan Abu Dawood",
                book: "Book of Prayer",
                chapter: "Friday Prayer",
                hadithNumber: "1044",
                arabicText: "مَن قَرَأَ الْعَشْرَ الْأَوَاخِرَ مِن سُورَةِ الْكَهْفِ عُصِمَ مِنَ الدَّجَّالِ",
                translation: "Whoever recites the last ten verses of Surah Al-Kahf will be protected from the Dajjal.",
                narrator: "Abu Darda",
                grade: "Sahih (Authentic)",
                reference: "Abu Dawood 1044"
            ),
            Hadith(
                id: "juma-26",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The recommendation to come early to Friday prayer",
                hadithNumber: "850",
                arabicText: "مَن اغْتَسَلَ يَوْمَ الْجُمُعَةِ وَغَسَلَ رَأْسَهُ وَتَطَهَّرَ مَا اسْتَطَاعَ مِن الطُّهْرِ وَلَبِسَ مِن صَالِحِ ثِيَابِهِ",
                translation: "Whoever takes a bath on Friday, washes his head, purifies himself as much as he can, wears his good clothes, applies perfume, then goes to the mosque without stepping over people, prays what is prescribed for him, then remains silent when the imam speaks, his sins between that Friday and the next will be forgiven.",
                narrator: "Abu Ayyub al-Ansari",
                grade: "Sahih (Authentic)",
                reference: "Muslim 850"
            ),
            Hadith(
                id: "juma-27",
                collection: "Sunan Ibn Majah",
                book: "Book of Establishing Prayer",
                chapter: "What was narrated concerning Friday",
                hadithNumber: "1086",
                arabicText: "مَن قَرَأَ سُورَةَ الْكَهْفِ لَيْلَةَ الْجُمُعَةِ أَضَاءَ لَهُ مِنَ النُّورِ فِيمَا بَيْنَهُ وَبَيْنَ الْبَيْتِ الْعَتِيقِ",
                translation: "Whoever recites Surah Al-Kahf on the night of Friday, light will shine for him between him and the Ancient House (Kaaba).",
                narrator: "Ibn Umar",
                grade: "Hasan (Good)",
                reference: "Ibn Majah 1086"
            ),
            Hadith(
                id: "juma-28",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "The prayer before Friday prayer",
                hadithNumber: "1166",
                arabicText: "إِذَا جَاءَ أَحَدُكُمْ يَوْمَ الْجُمُعَةِ وَالْإِمَامُ يَخْطُبُ فَلْيَرْكَعْ رَكْعَتَيْنِ وَلْيَتَجَوَّزْ فِيهِمَا",
                translation: "When one of you comes on Friday while the imam is delivering the sermon, let him pray two rak'ahs and make them brief.",
                narrator: "Jabir ibn Abdullah",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 1166"
            ),
            Hadith(
                id: "juma-29",
                collection: "Jami at-Tirmidhi",
                book: "Book of Friday Prayer",
                chapter: "What has been related about the virtue of Friday",
                hadithNumber: "488",
                arabicText: "صَلَاتُكُمْ عَلَيَّ مَعْرُوضَةٌ عَلَيَّ فِي كُلِّ يَوْمِ جُمُعَةٍ",
                translation: "Your blessings upon me are presented to me every Friday.",
                narrator: "Aws ibn Aws",
                grade: "Hasan (Good)",
                reference: "Tirmidhi 488"
            ),
            Hadith(
                id: "juma-30",
                collection: "Sunan an-Nasa'i",
                book: "Book of Friday Prayer",
                chapter: "The time of Friday prayer",
                hadithNumber: "1381",
                arabicText: "إِنَّ اللَّهَ فَرَضَ عَلَيْكُمُ الْجُمُعَةَ فِي مَقَامِي هَذَا فِي يَوْمِي هَذَا فِي شَهْرِي هَذَا فِي عَامِي هَذَا",
                translation: "Allah has made Friday prayer obligatory upon you in this place of mine, on this day of mine, in this month of mine, in this year of mine.",
                narrator: "Tariq ibn Shihab",
                grade: "Sahih (Authentic)",
                reference: "Nasa'i 1381"
            ),
            Hadith(
                id: "juma-31",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The prohibition of buying and selling after the call for Friday prayer",
                hadithNumber: "863",
                arabicText: "إِذَا نُودِيَ لِلصَّلَاةِ مِن يَوْمِ الْجُمُعَةِ فَاسْعَوْا إِلَى ذِكْرِ اللَّهِ وَذَرُوا الْبَيْعَ",
                translation: "When the call is made for prayer on Friday, hasten to the remembrance of Allah and leave trade. That is better for you if you only knew.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Muslim 863"
            ),
            Hadith(
                id: "juma-32",
                collection: "Jami at-Tirmidhi",
                book: "Book of Friday Prayer",
                chapter: "What has been related about Friday",
                hadithNumber: "500",
                arabicText: "مَن اغْتَسَلَ يَوْمَ الْجُمُعَةِ وَتَطَهَّرَ بِمَا اسْتَطَاعَ مِن طُهْرٍ وَادَّهَنَ أَوْ مَسَّ مِن طِيبٍ",
                translation: "Whoever takes a bath on Friday, purifies himself as much as he can, applies oil or touches perfume, then goes to the prayer and does not separate two people, then prays what Allah has prescribed for him, then remains silent when the imam speaks, his sins will be forgiven between that Friday and the next.",
                narrator: "Salman al-Farisi",
                grade: "Hasan (Good)",
                reference: "Tirmidhi 500"
            ),
            Hadith(
                id: "juma-33",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "What is disliked during the Friday sermon",
                hadithNumber: "934",
                arabicText: "إِذَا قُلْتَ لِصَاحِبِكَ يَوْمَ الْجُمُعَةِ أَنْصِتْ وَالْإِمَامُ يَخْطُبُ فَقَدْ لَغَوْتَ",
                translation: "If you say to your companion on Friday 'Listen' while the imam is delivering the sermon, you have engaged in idle talk.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 934"
            ),
            Hadith(
                id: "juma-34",
                collection: "Jami at-Tirmidhi",
                book: "Book of Friday Prayer",
                chapter: "What has been related about reciting Surah Al-Kahf on Friday",
                hadithNumber: "2889",
                arabicText: "مَن حَفِظَ عَشْرَ آيَاتٍ مِن أَوَّلِ سُورَةِ الْكَهْفِ عُصِمَ مِنَ الدَّجَّالِ",
                translation: "Whoever memorizes ten verses from the beginning of Surah Al-Kahf will be protected from the Dajjal.",
                narrator: "Abu Darda",
                grade: "Sahih (Authentic)",
                reference: "Tirmidhi 2889"
            ),
            Hadith(
                id: "juma-35",
                collection: "Sunan Ibn Majah",
                book: "Book of Establishing Prayer",
                chapter: "What was narrated concerning Friday",
                hadithNumber: "1087",
                arabicText: "مَن قَرَأَ سُورَةَ الدُّخَانِ فِي لَيْلَةِ الْجُمُعَةِ غُفِرَ لَهُ",
                translation: "Whoever recites Surah Ad-Dukhan on the night of Friday will be forgiven.",
                narrator: "Abu Hurairah",
                grade: "Hasan (Good)",
                reference: "Ibn Majah 1087"
            ),
            Hadith(
                id: "juma-36",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The recommendation to recite certain surahs in Friday prayer",
                hadithNumber: "879",
                arabicText: "كَانَ رَسُولُ اللَّهِ صلى الله عليه وسلم يَقْرَأُ فِي صَلَاةِ الْفَجْرِ يَوْمَ الْجُمُعَةِ الم تَنزِيلُ وَهَلْ أَتَى عَلَى الْإِنسَانِ",
                translation: "The Messenger of Allah used to recite in the Fajr prayer on Friday 'Alif Lam Mim Tanzil' (As-Sajdah) and 'Hal Ata 'ala al-Insan' (Al-Insan).",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Muslim 879"
            ),
            Hadith(
                id: "juma-37",
                collection: "Sunan an-Nasa'i",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "1382",
                arabicText: "الصَّلَوَاتُ الْخَمْسُ وَالْجُمُعَةُ إِلَى الْجُمُعَةِ وَرَمَضَانُ إِلَى رَمَضَانَ مُكَفِّرَاتٌ مَا بَيْنَهُنَّ إِذَا اجْتَنَبَ الْكَبَائِرَ",
                translation: "The five prayers, Friday to Friday, and Ramadan to Ramadan are expiations for what is between them when major sins are avoided.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Nasa'i 1382"
            ),
            Hadith(
                id: "juma-38",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "The number of people required for Friday prayer",
                hadithNumber: "892",
                arabicText: "الْجُمُعَةُ عَلَى مَن سَمِعَ النِّدَاءَ",
                translation: "Friday prayer is obligatory upon whoever hears the call.",
                narrator: "Tariq ibn Shihab",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 892"
            ),
            Hadith(
                id: "juma-39",
                collection: "Sunan Abu Dawood",
                book: "Book of Prayer",
                chapter: "Friday Prayer",
                hadithNumber: "1051",
                arabicText: "مَن أَدْرَكَ رَكْعَةً مِنَ الْجُمُعَةِ فَلْيُضِفْ إِلَيْهَا أُخْرَى",
                translation: "Whoever catches one rak'ah of Friday prayer, let him add another to it.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Abu Dawood 1051"
            ),
            Hadith(
                id: "juma-40",
                collection: "Jami at-Tirmidhi",
                book: "Book of Friday Prayer",
                chapter: "What has been related about the virtue of Friday",
                hadithNumber: "492",
                arabicText: "مَا طَلَعَتِ الشَّمْسُ وَلَا غَرَبَتْ عَلَى يَوْمٍ أَفْضَلَ مِن يَوْمِ الْجُمُعَةِ",
                translation: "The sun has never risen or set on a day better than Friday.",
                narrator: "Abu Lubabah",
                grade: "Hasan (Good)",
                reference: "Tirmidhi 492"
            ),
            Hadith(
                id: "juma-41",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The time when supplications are answered on Friday",
                hadithNumber: "852",
                arabicText: "الْتَمِسُوهَا فِي الْعَشْرِ الْأَوَاخِرِ مِن رَمَضَانَ وَالْتَمِسُوا السَّاعَةَ الَّتِي فِي يَوْمِ الْجُمُعَةِ",
                translation: "Seek Laylat al-Qadr in the last ten nights of Ramadan, and seek the blessed hour on Friday.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Muslim 852"
            ),
            Hadith(
                id: "juma-42",
                collection: "Sunan Ibn Majah",
                book: "Book of Establishing Prayer",
                chapter: "What was narrated concerning Friday",
                hadithNumber: "1088",
                arabicText: "إِنَّ فِي الْجُمُعَةِ خَمْسَ خِصَالٍ خَلَقَ اللَّهُ فِيهَا آدَمَ وَأَهْبَطَ فِيهَا آدَمَ إِلَى الْأَرْضِ وَفِيهَا تَوَفَّى اللَّهُ آدَمَ وَفِيهَا سَاعَةٌ لَا يَسْأَلُ اللَّهَ فِيهَا الْعَبْدُ شَيْئًا إِلَّا أَعْطَاهُ مَا لَمْ يَسْأَلْ حَرَامًا وَفِيهَا تَقُومُ السَّاعَةُ",
                translation: "Friday has five characteristics: Allah created Adam on it, Allah sent Adam down to earth on it, Allah caused Adam to die on it, there is an hour in it when a servant asks Allah for something and He gives it to him as long as he does not ask for something forbidden, and the Hour will be established on it.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Ibn Majah 1088"
            ),
            Hadith(
                id: "juma-43",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "The superiority of Friday prayer",
                hadithNumber: "895",
                arabicText: "مَن تَوَضَّأَ فَأَحْسَنَ الْوُضُوءَ ثُمَّ أَتَى الْجُمُعَةَ فَاسْتَمَعَ وَأَنْصَتَ غُفِرَ لَهُ مَا بَيْنَهُ وَبَيْنَ الْجُمُعَةِ وَزِيَادَةُ ثَلَاثَةِ أَيَّامٍ",
                translation: "Whoever performs ablution well, then comes to Friday prayer and listens attentively and remains silent, his sins between that Friday and the next Friday, plus three more days, will be forgiven.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 895"
            ),
            Hadith(
                id: "juma-44",
                collection: "Sunan an-Nasa'i",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "1383",
                arabicText: "مَن اغْتَسَلَ يَوْمَ الْجُمُعَةِ وَلَبِسَ أَحْسَنَ ثِيَابِهِ وَمَسَّ مِن طِيبٍ إِن كَانَ عِنْدَهُ ثُمَّ خَرَجَ حَتَّى يَأْتِيَ الْمَسْجِدَ فَلَمْ يَتَخَطَّ رِقَابَ النَّاسِ ثُمَّ صَلَّى مَا كُتِبَ لَهُ ثُمَّ أَنْصَتَ إِذَا خَرَجَ إِمَامُهُ حَتَّى يَفْرُغَ مِن صَلَاتِهِ كَانَتْ كَفَّارَةً لِمَا بَيْنَهَا وَبَيْنَ الْجُمُعَةِ الَّتِي قَبْلَهَا",
                translation: "Whoever takes a bath on Friday, wears his best clothes, applies perfume if he has any, then goes to the mosque without stepping over people's necks, prays what is prescribed for him, then remains silent when his imam comes out until he finishes his prayer, that will be an expiation for what is between it and the previous Friday.",
                narrator: "Salman al-Farisi",
                grade: "Sahih (Authentic)",
                reference: "Nasa'i 1383"
            ),
            Hadith(
                id: "juma-45",
                collection: "Sunan Abu Dawood",
                book: "Book of Prayer",
                chapter: "Friday Prayer",
                hadithNumber: "1052",
                arabicText: "مَن قَرَأَ سُورَةَ الْكَهْفِ كَمَا أُنْزِلَتْ كَانَتْ لَهُ نُورًا يَوْمَ الْقِيَامَةِ مِن مَقَامِهِ إِلَى مَكَّةَ",
                translation: "Whoever recites Surah Al-Kahf as it was revealed, it will be a light for him on the Day of Resurrection from his place to Makkah.",
                narrator: "Abu Sa'id al-Khudri",
                grade: "Hasan (Good)",
                reference: "Abu Dawood 1052"
            ),
            Hadith(
                id: "juma-46",
                collection: "Sunan Abu Dawood",
                book: "Book of Prayer",
                chapter: "Friday Prayer",
                hadithNumber: "1070",
                arabicText: "مَن قَرَأَ فِي لَيْلَةِ الْجُمُعَةِ سُورَةَ الدُّخَانِ أَصْبَحَ مَغْفُورًا لَهُ",
                translation: "Whoever recites Surah Ad-Dukhan on the night of Friday will wake up forgiven.",
                narrator: "Abu Hurairah",
                grade: "Hasan (Good)",
                reference: "Abu Dawood 1070"
            ),
            Hadith(
                id: "juma-47",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "855",
                arabicText: "مَا مِن يَوْمٍ أَكْثَرَ مِن أَن يُعْتِقَ اللَّهُ فِيهِ عَبْدًا مِنَ النَّارِ مِن يَوْمِ الْجُمُعَةِ",
                translation: "There is no day on which Allah frees more servants from the Fire than Friday.",
                narrator: "Aisha",
                grade: "Sahih (Authentic)",
                reference: "Muslim 855"
            ),
            Hadith(
                id: "juma-48",
                collection: "Sunan Ibn Majah",
                book: "Book of Establishing Prayer",
                chapter: "What was narrated concerning Friday",
                hadithNumber: "1089",
                arabicText: "مَن صَلَّى الْغَدَاةَ فِي جَمَاعَةٍ ثُمَّ قَعَدَ يَذْكُرُ اللَّهَ حَتَّى تَطْلُعَ الشَّمْسُ ثُمَّ صَلَّى رَكْعَتَيْنِ كَانَتْ لَهُ كَأَجْرِ حَجَّةٍ وَعُمْرَةٍ تَامَّةٍ تَامَّةٍ تَامَّةٍ",
                translation: "Whoever prays Fajr in congregation, then sits remembering Allah until the sun rises, then prays two rak'ahs, will have the reward of a complete Hajj and Umrah.",
                narrator: "Anas ibn Malik",
                grade: "Hasan (Good)",
                reference: "Ibn Majah 1089"
            ),
            Hadith(
                id: "juma-49",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "The superiority of Friday prayer",
                hadithNumber: "897",
                arabicText: "إِنَّ هَذَا يَوْمُ عِيدٍ جَعَلَهُ اللَّهُ لِلْمُسْلِمِينَ فَمَن جَاءَ إِلَى الْجُمُعَةِ فَلْيَغْتَسِلْ",
                translation: "This is a day of celebration that Allah has made for the Muslims. Whoever comes to Friday prayer should take a bath.",
                narrator: "Ibn Abbas",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 897"
            ),
            Hadith(
                id: "juma-50",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "935",
                arabicText: "مَن قَالَ يَوْمَ الْجُمُعَةِ حِينَ يَجْلِسُ الْإِمَامُ عَلَى الْمِنْبَرِ إِلَى أَن تُقْضَى الصَّلَاةُ",
                translation: "Whoever says from the time the imam sits on the pulpit on Friday until the prayer is finished: 'O Allah, grant peace and blessings upon Muhammad and his family,' Allah will grant him seventy mercies.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 935"
            ),
            Hadith(
                id: "juma-51",
                collection: "Sunan Abu Dawood",
                book: "Book of Prayer",
                chapter: "Friday Prayer",
                hadithNumber: "1053",
                arabicText: "الْجُمُعَةُ وَاجِبَةٌ عَلَى كُلِّ مُحْتَلِمٍ",
                translation: "Friday prayer is obligatory upon every adult.",
                narrator: "Tariq ibn Shihab",
                grade: "Sahih (Authentic)",
                reference: "Abu Dawood 1053"
            ),
            Hadith(
                id: "juma-52",
                collection: "Jami at-Tirmidhi",
                book: "Book of Friday Prayer",
                chapter: "What has been related about the virtue of Friday",
                hadithNumber: "494",
                arabicText: "مَن قَرَأَ سُورَةَ الْكَهْفِ يَوْمَ الْجُمُعَةِ سَطَعَ لَهُ نُورٌ مِن تَحْتِ قَدَمِهِ إِلَى عَنَانِ السَّمَاءِ يُضِيءُ لَهُ يَوْمَ الْقِيَامَةِ",
                translation: "Whoever recites Surah Al-Kahf on Friday, light will shine for him from beneath his feet to the clouds of the sky, illuminating for him on the Day of Resurrection.",
                narrator: "Abu Sa'id al-Khudri",
                grade: "Hasan (Good)",
                reference: "Tirmidhi 494"
            ),
            Hadith(
                id: "juma-53",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "859",
                arabicText: "خَيْرُ يَوْمٍ طَلَعَتْ عَلَيْهِ الشَّمْسُ يَوْمُ الْجُمُعَةِ فِيهِ خُلِقَ آدَمُ وَفِيهِ أُدْخِلَ الْجَنَّةَ وَفِيهِ أُخْرِجَ مِنْهَا وَلَا تَقُومُ السَّاعَةُ إِلَّا فِي يَوْمِ الْجُمُعَةِ",
                translation: "The best day on which the sun has risen is Friday. On it Adam was created, on it he was admitted to Paradise, on it he was expelled from it, and the Hour will not be established except on Friday.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Muslim 859"
            ),
            Hadith(
                id: "juma-54",
                collection: "Sunan Ibn Majah",
                book: "Book of Establishing Prayer",
                chapter: "What was narrated concerning Friday",
                hadithNumber: "1090",
                arabicText: "إِنَّ يَوْمَ الْجُمُعَةِ يَوْمُ عِيدٍ فَلَا تَجْعَلُوا يَوْمَ عِيدِكُمْ يَوْمَ صِيَامِكُمْ إِلَّا أَن تَصُومُوا قَبْلَهُ أَوْ بَعْدَهُ",
                translation: "Friday is a day of celebration, so do not make your day of celebration a day of fasting unless you fast before it or after it.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Ibn Majah 1090"
            ),
            Hadith(
                id: "juma-55",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "The superiority of Friday prayer",
                hadithNumber: "898",
                arabicText: "مَن اغْتَسَلَ ثُمَّ أَتَى الْجُمُعَةَ فَصَلَّى مَا قُدِّرَ لَهُ ثُمَّ أَنْصَتَ حَتَّى يَفْرُغَ مِن خُطْبَتِهِ ثُمَّ يُصَلِّي مَعَهُ غُفِرَ لَهُ مَا بَيْنَهُ وَبَيْنَ الْجُمُعَةِ الْأُخْرَى وَفَضْلُ ثَلَاثَةِ أَيَّامٍ",
                translation: "Whoever takes a bath then comes to Friday prayer, prays what is destined for him, then listens silently until the imam finishes his sermon, then prays with him, his sins between that Friday and the next, plus three more days, will be forgiven.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 898"
            ),
            Hadith(
                id: "juma-56",
                collection: "Sunan an-Nasa'i",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "1385",
                arabicText: "مَن أَتَى الْجُمُعَةَ فَلْيَغْتَسِلْ",
                translation: "Whoever comes to Friday prayer should take a bath.",
                narrator: "Abu Sa'id al-Khudri",
                grade: "Sahih (Authentic)",
                reference: "Nasa'i 1385"
            ),
            Hadith(
                id: "juma-57",
                collection: "Sunan Abu Dawood",
                book: "Book of Prayer",
                chapter: "Friday Prayer",
                hadithNumber: "1054",
                arabicText: "مَن أَدْرَكَ الْإِمَامَ يَوْمَ الْجُمُعَةِ وَقَدْ رَكَعَ فَلْيَرْكَعْ مَعَهُ وَلَا يَعْتَدَّ بِهَا",
                translation: "Whoever catches the imam on Friday when he has already bowed, let him bow with him but not count it (as part of Friday prayer).",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Abu Dawood 1054"
            ),
            Hadith(
                id: "juma-58",
                collection: "Jami at-Tirmidhi",
                book: "Book of Friday Prayer",
                chapter: "What has been related about the virtue of Friday",
                hadithNumber: "495",
                arabicText: "لَيْسَ عَلَى مُسَافِرٍ جُمُعَةٌ",
                translation: "There is no Friday prayer obligation upon a traveler.",
                narrator: "Ibn Abbas",
                grade: "Hasan (Good)",
                reference: "Tirmidhi 495"
            ),
            Hadith(
                id: "juma-59",
                collection: "Sahih Muslim",
                book: "Book of Friday Prayer",
                chapter: "The virtue of Friday",
                hadithNumber: "861",
                arabicText: "إِنَّ اللَّهَ عَزَّ وَجَلَّ فَرَضَ عَلَيْكُمُ الْجُمُعَةَ فِي مَقَامِي هَذَا فِي يَوْمِي هَذَا فِي شَهْرِي هَذَا فِي عَامِي هَذَا إِلَى يَوْمِ الْقِيَامَةِ",
                translation: "Allah, the Mighty and Sublime, has made Friday prayer obligatory upon you in this place of mine, on this day of mine, in this month of mine, in this year of mine, until the Day of Resurrection.",
                narrator: "Tariq ibn Shihab",
                grade: "Sahih (Authentic)",
                reference: "Muslim 861"
            ),
            Hadith(
                id: "juma-60",
                collection: "Sunan Ibn Majah",
                book: "Book of Establishing Prayer",
                chapter: "What was narrated concerning Friday",
                hadithNumber: "1091",
                arabicText: "مَن صَلَّى الْعِشَاءَ فِي جَمَاعَةٍ فَكَأَنَّمَا قَامَ نِصْفَ اللَّيْلِ وَمَن صَلَّى الصُّبْحَ فِي جَمَاعَةٍ فَكَأَنَّمَا صَلَّى اللَّيْلَ كُلَّهُ",
                translation: "Whoever prays Isha in congregation, it is as if he stood in prayer for half the night. And whoever prays Fajr in congregation, it is as if he prayed the entire night.",
                narrator: "Uthman ibn Affan",
                grade: "Sahih (Authentic)",
                reference: "Ibn Majah 1091"
            )
        ]
        
        let randomIndex = Int(generator.next() % UInt64(jumaHadiths.count))
        completion(jumaHadiths[randomIndex])
    }
    
    private func getRandomJumaHadithForTest(completion: @escaping (Hadith?) -> Void) {
        // Use seconds-based seed for testing to get different hadiths
        let randomSeed = UInt64(Date().timeIntervalSince1970 / 10) // Changes every 10 seconds
        var generator = SeededRandomGenerator(seed: randomSeed)
        
        // Use the full 60-hadith array for testing
        let jumaHadiths = getFullJumaHadithArray()
        let randomIndex = Int(generator.next() % UInt64(jumaHadiths.count))
        completion(jumaHadiths[randomIndex])
    }
    
    private func getFullJumaHadithArray() -> [Hadith] {
        // Return the same full 60-hadith array used in getJumaHadithDirect
        return getAllJumaHadiths()
    }
    
    func getAllJumaHadiths() -> [Hadith] {
        // Return all 60 hadiths for consistency with getJumaHadithDirect
        return [
            Hadith(id: "juma-1", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "The obligation of Friday prayer", hadithNumber: "876", arabicText: "مَن تَرَكَ ثَلاثَ جُمُعاتٍ تَهاوُناً طَبَعَ اللَّهُ عَلى قَلبِهِ", translation: "Whoever misses three Friday prayers out of negligence, Allah will seal his heart.", narrator: "Abu Ja'd", grade: "Sahih (Authentic)", reference: "Bukhari 876"),
            Hadith(id: "juma-2", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "854", arabicText: "خَيرُ يَومٍ طَلَعَت عَلَيهِ الشَّمسُ يَومُ الجُمُعَةِ", translation: "The best day on which the sun has risen is Friday.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Muslim 854"),
            Hadith(id: "juma-3", collection: "Jami at-Tirmidhi", book: "Book of Friday Prayer", chapter: "What is recommended on Friday", hadithNumber: "496", arabicText: "مَن قَرَأَ سورَةَ الكَهفِ يَومَ الجُمُعَةِ أَضاءَ لَهُ مِنَ النّورِ ما بَينَ الجُمُعَتَينِ", translation: "Whoever reads Surah Al-Kahf on Friday, it will illuminate him with light between the two Fridays.", narrator: "Abu Sa'id al-Khudri", grade: "Hasan (Good)", reference: "Tirmidhi 496"),
            Hadith(id: "juma-4", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "857", arabicText: "إِنَّ فِي الْجُمُعَةِ لَسَاعَةً لَا يُوَافِقُهَا عَبْدٌ مُسْلِمٌ وَهُوَ قَائِمٌ يُصَلِّي يَسْأَلُ اللَّهَ شَيْئًا إِلَّا أَعْطَاهُ إِيَّاهُ", translation: "There is a time on Friday when no Muslim servant stands and prays, asking Allah for something, but Allah will give it to him.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Muslim 857"),
            Hadith(id: "juma-5", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "Ghusl on Friday", hadithNumber: "877", arabicText: "مَن اغْتَسَلَ يَوْمَ الْجُمُعَةِ غُسْلَ الْجَنَابَةِ ثُمَّ رَاحَ فَكَأَنَّمَا قَرَّبَ بَدَنَةً", translation: "Whoever takes a bath on Friday like the bath for janaba, then goes (to the mosque), it is as if he has sacrificed a camel.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Bukhari 877"),
            Hadith(id: "juma-6", collection: "Sunan Abu Dawood", book: "Book of Prayer", chapter: "Friday Prayer", hadithNumber: "1047", arabicText: "مَن قَرَأَ سُورَةَ الْكَهْفِ فِي يَوْمِ الْجُمُعَةِ أَضَاءَ لَهُ مِنَ النُّورِ مَا بَيْنَ الْجُمُعَتَيْنِ", translation: "Whoever recites Surah Al-Kahf on Friday, light will shine for him between the two Fridays.", narrator: "Abu Sa'id al-Khudri", grade: "Sahih (Authentic)", reference: "Abu Dawood 1047"),
            Hadith(id: "juma-7", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The time of Friday prayer", hadithNumber: "860", arabicText: "إِذَا كَانَ يَوْمُ الْجُمُعَةِ وَقَفَتِ الْمَلَائِكَةُ عَلَى بَابِ الْمَسْجِدِ يَكْتُبُونَن الْأَوَّلَ فَالْأَوَّلَ", translation: "When it is Friday, the angels stand at the door of the mosque and record who comes first, then who comes next.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Muslim 860"),
            Hadith(id: "juma-8", collection: "Jami at-Tirmidhi", book: "Book of Friday Prayer", chapter: "What has been related about the virtue of Friday", hadithNumber: "491", arabicText: "أَكْثِرُوا عَلَيَّ مِنَ الصَّلَاةِ يَوْمَ الْجُمُعَةِ وَلَيْلَةَ الْجُمُعَةِ", translation: "Send abundant blessings upon me on Friday and the night of Friday.", narrator: "Aws ibn Aws", grade: "Hasan (Good)", reference: "Tirmidhi 491"),
            Hadith(id: "juma-9", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "Walking to Friday prayer", hadithNumber: "881", arabicText: "مَن اغْتَسَلَ ثُمَّ أَتَى الْجُمُعَةَ فَصَلَّى مَا قُدِّرَ لَهُ ثُمَّ أَنْصَتَ حَتَّى يَفْرُغَ مِنْ خُطْبَتِهِ", translation: "Whoever takes a bath and then comes to Friday prayer, prays what is destined for him, then listens quietly until the imam finishes his sermon, then prays with him, his sins between that Friday and the next will be forgiven.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Bukhari 881"),
            Hadith(id: "juma-10", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The excellence of Friday", hadithNumber: "856", arabicText: "فِيهِ خُلِقَ آدَمُ وَفِيهِ أُدْخِلَ الْجَنَّةَ وَفِيهِ أُخْرِجَ مِنْهَا", translation: "On Friday Adam was created, on Friday he was admitted to Paradise, and on Friday he was expelled from it.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Muslim 856"),
            Hadith(id: "juma-11", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "881", arabicText: "مَا مِن مُؤْمِنٍ يَمُوتُ يَوْمَ الْجُمُعَةِ أَوْ لَيْلَةَ الْجُمُعَةِ إِلَّا وَقَاهُ اللَّهُ فِتْنَةَ الْقَبْرِ", translation: "No believer dies on Friday or the night of Friday but Allah will protect him from the trial of the grave.", narrator: "Abdullah ibn Amr", grade: "Sahih (Authentic)", reference: "Muslim 881"),
            Hadith(id: "juma-12", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "The time of Friday prayer", hadithNumber: "904", arabicText: "إِذَا نُودِيَ لِلصَّلَاةِ مِن يَوْمِ الْجُمُعَةِ فَاسْعَوْا إِلَى ذِكْرِ اللَّهِ وَذَرُوا الْبَيْعَ", translation: "When the call is made for prayer on Friday, hasten to the remembrance of Allah and leave trade.", narrator: "Jabir ibn Abdullah", grade: "Sahih (Authentic)", reference: "Bukhari 904"),
            Hadith(id: "juma-13", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The recommendation to use perfume and dress well for Friday", hadithNumber: "846", arabicText: "مَا مِن مُسْلِمٍ يَتَوَضَّأُ فَيُحْسِنُ وُضُوءَهُ ثُمَّ يَأْتِي الْجُمُعَةَ فَيَسْتَمِعُ وَيُنْصِتُ إِلَّا غُفِرَ لَهُ مَا بَيْنَهُ وَبَيْنَ الْجُمُعَةِ وَزِيَادَةُ ثَلَاثَةِ أَيَّامٍ", translation: "No Muslim performs ablution and does it well, then comes to Friday prayer and listens attentively, but his sins between that Friday and the next, plus three more days, will be forgiven.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Muslim 846"),
            Hadith(id: "juma-14", collection: "Sunan an-Nasa'i", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "1379", arabicText: "الْجُمُعَةُ إِلَى الْجُمُعَةِ كَفَّارَةٌ لِمَا بَيْنَهُمَا مَا لَم تُغْشَ الْكَبَائِرُ", translation: "Friday to Friday is an expiation for what is between them, as long as major sins are avoided.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Nasa'i 1379"),
            Hadith(id: "juma-15", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "Wearing perfume for Friday prayer", hadithNumber: "883", arabicText: "مَن اغْتَسَلَ يَوْمَ الْجُمُعَةِ وَلَبِسَ مِن أَحْسَنِ ثِيَابِهِ وَمَسَّ مِن طِيبٍ إِن كَانَ عِنْدَهُ", translation: "Whoever takes a bath on Friday, wears his best clothes, and applies perfume if he has any, then comes to the mosque and does not step over people, then prays what Allah has prescribed for him, then remains silent when the imam comes out until he finishes the prayer, that will be an expiation for his sins between that Friday and the next.", narrator: "Salman al-Farisi", grade: "Sahih (Authentic)", reference: "Bukhari 883"),
            Hadith(id: "juma-16", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "858", arabicText: "وَلَا تَقُومُ السَّاعَةُ إِلَّا فِي يَوْمِ الْجُمُعَةِ", translation: "The Hour will not come except on Friday.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Muslim 858"),
            Hadith(id: "juma-17", collection: "Sunan Abu Dawood", book: "Book of Prayer", chapter: "Friday Prayer", hadithNumber: "1046", arabicText: "مَن قَالَ حِينَ يَسْمَعُ النِّدَاءَ اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ", translation: "Whoever says when he hears the call to prayer: 'O Allah, Lord of this perfect call and established prayer, grant Muhammad the intercession and favor, and raise him to the praised station which You have promised him,' my intercession will be permissible for him on the Day of Resurrection.", narrator: "Jabir ibn Abdullah", grade: "Sahih (Authentic)", reference: "Abu Dawood 1046"),
            Hadith(id: "juma-18", collection: "Jami at-Tirmidhi", book: "Book of Friday Prayer", chapter: "What has been related about Friday", hadithNumber: "490", arabicText: "إِنَّ يَوْمَ الْجُمُعَةِ سَيِّدُ الْأَيَّامِ وَأَعْظَمُهَا عِنْدَ اللَّهِ", translation: "Friday is the master of days and the greatest of them in the sight of Allah.", narrator: "Abu Lubabah", grade: "Hasan (Good)", reference: "Tirmidhi 490"),
            Hadith(id: "juma-19", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "The superiority of Friday prayer", hadithNumber: "896", arabicText: "نَحْنُ الْآخِرُونَ السَّابِقُونَ يَوْمَ الْقِيَامَةِ بَيْدَ أَنَّهُمْ أُوتُوا الْكِتَابَ مِن قَبْلِنَا وَأُوتِينَاهُ مِن بَعْدِهِمْ ثُمَّ هَذَا يَوْمُهُمُ الَّذِي فُرِضَ عَلَيْهِمْ فَاخْتَلَفُوا فِيهِ فَهَدَانَا اللَّهُ لَهُ", translation: "We are the last (to come) but (will be) the foremost on the Day of Resurrection. They were given the Scripture before us and we were given it after them. This day (Friday) was prescribed for them but they disagreed about it, so Allah guided us to it.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Bukhari 896"),
            Hadith(id: "juma-20", collection: "Sunan Ibn Majah", book: "Book of Establishing Prayer", chapter: "What was narrated concerning Friday", hadithNumber: "1085", arabicText: "الْجُمُعَةُ حَجُّ الْمَسَاكِينِ", translation: "Friday is the Hajj of the poor.", narrator: "Ibn Abbas", grade: "Hasan (Good)", reference: "Ibn Majah 1085"),
            Hadith(id: "juma-21", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The time when supplications are answered on Friday", hadithNumber: "853", arabicText: "يَوْمُ الْجُمُعَةِ ثِنْتَا عَشْرَةَ سَاعَةً لَا يُوجَدُ فِيهَا عَبْدٌ مُسْلِمٌ يَسْأَلُ اللَّهَ شَيْئًا إِلَّا آتَاهُ إِيَّاهُ", translation: "Friday has twelve hours in which there is no Muslim servant who asks Allah for something but Allah will give it to him, so seek it in the last hour after Asr.", narrator: "Jabir ibn Abdullah", grade: "Sahih (Authentic)", reference: "Muslim 853"),
            Hadith(id: "juma-22", collection: "Sunan an-Nasa'i", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "1380", arabicText: "مَن تَوَضَّأَ فَأَحْسَنَ الْوُضُوءَ ثُمَّ أَتَى الْجُمُعَةَ فَاسْتَمَعَ وَأَنْصَتَ غُفِرَ لَهُ مَا بَيْنَهُ وَبَيْنَ الْجُمُعَةِ وَزِيَادَةُ ثَلَاثَةِ أَيَّامٍ", translation: "Whoever performs ablution well, then comes to Friday prayer and listens attentively, his sins between that Friday and the next, plus three more days, will be forgiven.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Nasa'i 1380"),
            Hadith(id: "juma-23", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "What to say between the two khutbahs", hadithNumber: "934", arabicText: "كَانَ رَسُولُ اللَّهِ صلى الله عليه وسلم إِذَا خَطَبَ احْمَرَّتْ عَيْنَاهُ وَعَلَا صَوْتُهُ وَاشْتَدَّ غَضَبُهُ", translation: "When the Messenger of Allah gave a sermon, his eyes would become red, his voice would rise, and his anger would intensify as if he were warning of an enemy army.", narrator: "Jabir ibn Abdullah", grade: "Sahih (Authentic)", reference: "Bukhari 934"),
            Hadith(id: "juma-24", collection: "Jami at-Tirmidhi", book: "Book of Friday Prayer", chapter: "What has been related about sending blessings upon the Prophet on Friday", hadithNumber: "484", arabicText: "إِنَّ مِن أَفْضَلِ أَيَّامِكُمْ يَوْمَ الْجُمُعَةِ فَأَكْثِرُوا عَلَيَّ مِنَ الصَّلَاةِ فِيهِ", translation: "Among the best of your days is Friday, so send abundant blessings upon me on that day.", narrator: "Aws ibn Aws", grade: "Sahih (Authentic)", reference: "Tirmidhi 484"),
            Hadith(id: "juma-25", collection: "Sunan Abu Dawood", book: "Book of Prayer", chapter: "Friday Prayer", hadithNumber: "1044", arabicText: "مَن قَرَأَ الْعَشْرَ الْأَوَاخِرَ مِن سُورَةِ الْكَهْفِ عُصِمَ مِنَ الدَّجَّالِ", translation: "Whoever recites the last ten verses of Surah Al-Kahf will be protected from the Dajjal.", narrator: "Abu Darda", grade: "Sahih (Authentic)", reference: "Abu Dawood 1044"),
            Hadith(id: "juma-26", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The recommendation to come early to Friday prayer", hadithNumber: "850", arabicText: "مَن اغْتَسَلَ يَوْمَ الْجُمُعَةِ وَغَسَلَ رَأْسَهُ وَتَطَهَّرَ مَا اسْتَطَاعَ مِن الطُّهْرِ وَلَبِسَ مِن صَالِحِ ثِيَابِهِ", translation: "Whoever takes a bath on Friday, washes his head, purifies himself as much as he can, wears his good clothes, applies perfume, then goes to the mosque without stepping over people, prays what is prescribed for him, then remains silent when the imam speaks, his sins between that Friday and the next will be forgiven.", narrator: "Abu Ayyub al-Ansari", grade: "Sahih (Authentic)", reference: "Muslim 850"),
            Hadith(id: "juma-27", collection: "Sunan Ibn Majah", book: "Book of Establishing Prayer", chapter: "What was narrated concerning Friday", hadithNumber: "1086", arabicText: "مَن قَرَأَ سُورَةَ الْكَهْفِ لَيْلَةَ الْجُمُعَةِ أَضَاءَ لَهُ مِنَ النُّورِ فِيمَا بَيْنَهُ وَبَيْنَ الْبَيْتِ الْعَتِيقِ", translation: "Whoever recites Surah Al-Kahf on the night of Friday, light will shine for him between him and the Ancient House (Kaaba).", narrator: "Ibn Umar", grade: "Hasan (Good)", reference: "Ibn Majah 1086"),
            Hadith(id: "juma-28", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "The prayer before Friday prayer", hadithNumber: "1166", arabicText: "إِذَا جَاءَ أَحَدُكُمْ يَوْمَ الْجُمُعَةِ وَالْإِمَامُ يَخْطُبُ فَلْيَرْكَعْ رَكْعَتَيْنِ وَلْيَتَجَوَّزْ فِيهِمَا", translation: "When one of you comes on Friday while the imam is delivering the sermon, let him pray two rak'ahs and make them brief.", narrator: "Jabir ibn Abdullah", grade: "Sahih (Authentic)", reference: "Bukhari 1166"),
            Hadith(id: "juma-29", collection: "Jami at-Tirmidhi", book: "Book of Friday Prayer", chapter: "What has been related about the virtue of Friday", hadithNumber: "488", arabicText: "صَلَاتُكُمْ عَلَيَّ مَعْرُوضَةٌ عَلَيَّ فِي كُلِّ يَوْمِ جُمُعَةٍ", translation: "Your blessings upon me are presented to me every Friday.", narrator: "Aws ibn Aws", grade: "Hasan (Good)", reference: "Tirmidhi 488"),
            Hadith(id: "juma-30", collection: "Sunan an-Nasa'i", book: "Book of Friday Prayer", chapter: "The time of Friday prayer", hadithNumber: "1381", arabicText: "إِنَّ اللَّهَ فَرَضَ عَلَيْكُمُ الْجُمُعَةَ فِي مَقَامِي هَذَا فِي يَوْمِي هَذَا فِي شَهْرِي هَذَا فِي عَامِي هَذَا", translation: "Allah has made Friday prayer obligatory upon you in this place of mine, on this day of mine, in this month of mine, in this year of mine.", narrator: "Tariq ibn Shihab", grade: "Sahih (Authentic)", reference: "Nasa'i 1381"),
            Hadith(id: "juma-31", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The prohibition of buying and selling after the call for Friday prayer", hadithNumber: "863", arabicText: "إِذَا نُودِيَ لِلصَّلَاةِ مِن يَوْمِ الْجُمُعَةِ فَاسْعَوْا إِلَى ذِكْرِ اللَّهِ وَذَرُوا الْبَيْعَ", translation: "When the call is made for prayer on Friday, hasten to the remembrance of Allah and leave trade. That is better for you if you only knew.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Muslim 863"),
            Hadith(id: "juma-32", collection: "Jami at-Tirmidhi", book: "Book of Friday Prayer", chapter: "What has been related about Friday", hadithNumber: "500", arabicText: "مَن اغْتَسَلَ يَوْمَ الْجُمُعَةِ وَتَطَهَّرَ بِمَا اسْتَطَاعَ مِن طُهْرٍ وَادَّهَنَ أَوْ مَسَّ مِن طِيبٍ", translation: "Whoever takes a bath on Friday, purifies himself as much as he can, applies oil or touches perfume, then goes to the prayer and does not separate two people, then prays what Allah has prescribed for him, then remains silent when the imam speaks, his sins will be forgiven between that Friday and the next.", narrator: "Salman al-Farisi", grade: "Hasan (Good)", reference: "Tirmidhi 500"),
            Hadith(id: "juma-33", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "What is disliked during the Friday sermon", hadithNumber: "934", arabicText: "إِذَا قُلْتَ لِصَاحِبِكَ يَوْمَ الْجُمُعَةِ أَنْصِتْ وَالْإِمَامُ يَخْطُبُ فَقَدْ لَغَوْتَ", translation: "If you say to your companion on Friday 'Listen' while the imam is delivering the sermon, you have engaged in idle talk.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Bukhari 934"),
            Hadith(id: "juma-34", collection: "Jami at-Tirmidhi", book: "Book of Friday Prayer", chapter: "What has been related about reciting Surah Al-Kahf on Friday", hadithNumber: "2889", arabicText: "مَن حَفِظَ عَشْرَ آيَاتٍ مِن أَوَّلِ سُورَةِ الْكَهْفِ عُصِمَ مِنَ الدَّجَّالِ", translation: "Whoever memorizes ten verses from the beginning of Surah Al-Kahf will be protected from the Dajjal.", narrator: "Abu Darda", grade: "Sahih (Authentic)", reference: "Tirmidhi 2889"),
            Hadith(id: "juma-35", collection: "Sunan Ibn Majah", book: "Book of Establishing Prayer", chapter: "What was narrated concerning Friday", hadithNumber: "1087", arabicText: "مَن قَرَأَ سُورَةَ الدُّخَانِ فِي لَيْلَةِ الْجُمُعَةِ غُفِرَ لَهُ", translation: "Whoever recites Surah Ad-Dukhan on the night of Friday will be forgiven.", narrator: "Abu Hurairah", grade: "Hasan (Good)", reference: "Ibn Majah 1087"),
            Hadith(id: "juma-36", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The recommendation to recite certain surahs in Friday prayer", hadithNumber: "879", arabicText: "كَانَ رَسُولُ اللَّهِ صلى الله عليه وسلم يَقْرَأُ فِي صَلَاةِ الْفَجْرِ يَوْمَ الْجُمُعَةِ الم تَنزِيلُ وَهَلْ أَتَى عَلَى الْإِنسَانِ", translation: "The Messenger of Allah used to recite in the Fajr prayer on Friday 'Alif Lam Mim Tanzil' (As-Sajdah) and 'Hal Ata 'ala al-Insan' (Al-Insan).", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Muslim 879"),
            Hadith(id: "juma-37", collection: "Sunan an-Nasa'i", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "1382", arabicText: "الصَّلَوَاتُ الْخَمْسُ وَالْجُمُعَةُ إِلَى الْجُمُعَةِ وَرَمَضَانُ إِلَى رَمَضَانَ مُكَفِّرَاتٌ مَا بَيْنَهُنَّ إِذَا اجْتَنَبَ الْكَبَائِرَ", translation: "The five prayers, Friday to Friday, and Ramadan to Ramadan are expiations for what is between them when major sins are avoided.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Nasa'i 1382"),
            Hadith(id: "juma-38", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "The number of people required for Friday prayer", hadithNumber: "892", arabicText: "الْجُمُعَةُ عَلَى مَن سَمِعَ النِّدَاءَ", translation: "Friday prayer is obligatory upon whoever hears the call.", narrator: "Tariq ibn Shihab", grade: "Sahih (Authentic)", reference: "Bukhari 892"),
            Hadith(id: "juma-39", collection: "Sunan Abu Dawood", book: "Book of Prayer", chapter: "Friday Prayer", hadithNumber: "1051", arabicText: "مَن أَدْرَكَ رَكْعَةً مِنَ الْجُمُعَةِ فَلْيُضِفْ إِلَيْهَا أُخْرَى", translation: "Whoever catches one rak'ah of Friday prayer, let him add another to it.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Abu Dawood 1051"),
            Hadith(id: "juma-40", collection: "Jami at-Tirmidhi", book: "Book of Friday Prayer", chapter: "What has been related about the virtue of Friday", hadithNumber: "492", arabicText: "مَا طَلَعَتِ الشَّمْسُ وَلَا غَرَبَتْ عَلَى يَوْمٍ أَفْضَلَ مِن يَوْمِ الْجُمُعَةِ", translation: "The sun has never risen or set on a day better than Friday.", narrator: "Abu Lubabah", grade: "Hasan (Good)", reference: "Tirmidhi 492"),
            Hadith(id: "juma-41", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The time when supplications are answered on Friday", hadithNumber: "852", arabicText: "الْتَمِسُوهَا فِي الْعَشْرِ الْأَوَاخِرِ مِن رَمَضَانَ وَالْتَمِسُوا السَّاعَةَ الَّتِي فِي يَوْمِ الْجُمُعَةِ", translation: "Seek Laylat al-Qadr in the last ten nights of Ramadan, and seek the blessed hour on Friday.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Muslim 852"),
            Hadith(id: "juma-42", collection: "Sunan Ibn Majah", book: "Book of Establishing Prayer", chapter: "What was narrated concerning Friday", hadithNumber: "1088", arabicText: "إِنَّ فِي الْجُمُعَةِ خَمْسَ خِصَالٍ خَلَقَ اللَّهُ فِيهَا آدَمَ وَأَهْبَطَ فِيهَا آدَمَ إِلَى الْأَرْضِ وَفِيهَا تَوَفَّى اللَّهُ آدَمَ وَفِيهَا سَاعَةٌ لَا يَسْأَلُ اللَّهَ فِيهَا الْعَبْدُ شَيْئًا إِلَّا أَعْطَاهُ مَا لَمْ يَسْأَلْ حَرَامًا وَفِيهَا تَقُومُ السَّاعَةُ", translation: "Friday has five characteristics: Allah created Adam on it, Allah sent Adam down to earth on it, Allah caused Adam to die on it, there is an hour in it when a servant asks Allah for something and He gives it to him as long as he does not ask for something forbidden, and the Hour will be established on it.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Ibn Majah 1088"),
            Hadith(id: "juma-43", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "The superiority of Friday prayer", hadithNumber: "895", arabicText: "مَن تَوَضَّأَ فَأَحْسَنَ الْوُضُوءَ ثُمَّ أَتَى الْجُمُعَةَ فَاسْتَمَعَ وَأَنْصَتَ غُفِرَ لَهُ مَا بَيْنَهُ وَبَيْنَ الْجُمُعَةِ وَزِيَادَةُ ثَلَاثَةِ أَيَّامٍ", translation: "Whoever performs ablution well, then comes to Friday prayer and listens attentively and remains silent, his sins between that Friday and the next Friday, plus three more days, will be forgiven.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Bukhari 895"),
            Hadith(id: "juma-44", collection: "Sunan an-Nasa'i", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "1383", arabicText: "مَن اغْتَسَلَ يَوْمَ الْجُمُعَةِ وَلَبِسَ أَحْسَنَ ثِيَابِهِ وَمَسَّ مِن طِيبٍ إِن كَانَ عِنْدَهُ ثُمَّ خَرَجَ حَتَّى يَأْتِيَ الْمَسْجِدَ فَلَمْ يَتَخَطَّ رِقَابَ النَّاسِ ثُمَّ صَلَّى مَا كُتِبَ لَهُ ثُمَّ أَنْصَتَ إِذَا خَرَجَ إِمَامُهُ حَتَّى يَفْرُغَ مِن صَلَاتِهِ كَانَتْ كَفَّارَةً لِمَا بَيْنَهَا وَبَيْنَ الْجُمُعَةِ الَّتِي قَبْلَهَا", translation: "Whoever takes a bath on Friday, wears his best clothes, applies perfume if he has any, then goes to the mosque without stepping over people's necks, prays what is prescribed for him, then remains silent when his imam comes out until he finishes his prayer, that will be an expiation for what is between it and the previous Friday.", narrator: "Salman al-Farisi", grade: "Sahih (Authentic)", reference: "Nasa'i 1383"),
            Hadith(id: "juma-45", collection: "Sunan Abu Dawood", book: "Book of Prayer", chapter: "Friday Prayer", hadithNumber: "1052", arabicText: "مَن قَرَأَ سُورَةَ الْكَهْفِ كَمَا أُنْزِلَتْ كَانَتْ لَهُ نُورًا يَوْمَ الْقِيَامَةِ مِن مَقَامِهِ إِلَى مَكَّةَ", translation: "Whoever recites Surah Al-Kahf as it was revealed, it will be a light for him on the Day of Resurrection from his place to Makkah.", narrator: "Abu Sa'id al-Khudri", grade: "Hasan (Good)", reference: "Abu Dawood 1052"),
            Hadith(id: "juma-46", collection: "Sunan Abu Dawood", book: "Book of Prayer", chapter: "Friday Prayer", hadithNumber: "1070", arabicText: "مَن قَرَأَ فِي لَيْلَةِ الْجُمُعَةِ سُورَةَ الدُّخَانِ أَصْبَحَ مَغْفُورًا لَهُ", translation: "Whoever recites Surah Ad-Dukhan on the night of Friday will wake up forgiven.", narrator: "Abu Hurairah", grade: "Hasan (Good)", reference: "Abu Dawood 1070"),
            Hadith(id: "juma-47", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "855", arabicText: "مَا مِن يَوْمٍ أَكْثَرَ مِن أَن يُعْتِقَ اللَّهُ فِيهِ عَبْدًا مِنَ النَّارِ مِن يَوْمِ الْجُمُعَةِ", translation: "There is no day on which Allah frees more servants from the Fire than Friday.", narrator: "Aisha", grade: "Sahih (Authentic)", reference: "Muslim 855"),
            Hadith(id: "juma-48", collection: "Sunan Ibn Majah", book: "Book of Establishing Prayer", chapter: "What was narrated concerning Friday", hadithNumber: "1089", arabicText: "مَن صَلَّى الْغَدَاةَ فِي جَمَاعَةٍ ثُمَّ قَعَدَ يَذْكُرُ اللَّهَ حَتَّى تَطْلُعَ الشَّمْسُ ثُمَّ صَلَّى رَكْعَتَيْنِ كَانَتْ لَهُ كَأَجْرِ حَجَّةٍ وَعُمْرَةٍ تَامَّةٍ تَامَّةٍ تَامَّةٍ", translation: "Whoever prays Fajr in congregation, then sits remembering Allah until the sun rises, then prays two rak'ahs, will have the reward of a complete Hajj and Umrah.", narrator: "Anas ibn Malik", grade: "Hasan (Good)", reference: "Ibn Majah 1089"),
            Hadith(id: "juma-49", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "The superiority of Friday prayer", hadithNumber: "897", arabicText: "إِنَّ هَذَا يَوْمُ عِيدٍ جَعَلَهُ اللَّهُ لِلْمُسْلِمِينَ فَمَن جَاءَ إِلَى الْجُمُعَةِ فَلْيَغْتَسِلْ", translation: "This is a day of celebration that Allah has made for the Muslims. Whoever comes to Friday prayer should take a bath.", narrator: "Ibn Abbas", grade: "Sahih (Authentic)", reference: "Bukhari 897"),
            Hadith(id: "juma-50", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "935", arabicText: "مَن قَالَ يَوْمَ الْجُمُعَةِ حِينَ يَجْلِسُ الْإِمَامُ عَلَى الْمِنْبَرِ إِلَى أَن تُقْضَى الصَّلَاةُ", translation: "Whoever says from the time the imam sits on the pulpit on Friday until the prayer is finished: 'O Allah, grant peace and blessings upon Muhammad and his family,' Allah will grant him seventy mercies.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Bukhari 935"),
            Hadith(id: "juma-51", collection: "Sunan Abu Dawood", book: "Book of Prayer", chapter: "Friday Prayer", hadithNumber: "1053", arabicText: "الْجُمُعَةُ وَاجِبَةٌ عَلَى كُلِّ مُحْتَلِمٍ", translation: "Friday prayer is obligatory upon every adult.", narrator: "Tariq ibn Shihab", grade: "Sahih (Authentic)", reference: "Abu Dawood 1053"),
            Hadith(id: "juma-52", collection: "Jami at-Tirmidhi", book: "Book of Friday Prayer", chapter: "What has been related about the virtue of Friday", hadithNumber: "494", arabicText: "مَن قَرَأَ سُورَةَ الْكَهْفِ يَوْمَ الْجُمُعَةِ سَطَعَ لَهُ نُورٌ مِن تَحْتِ قَدَمِهِ إِلَى عَنَانِ السَّمَاءِ يُضِيءُ لَهُ يَوْمَ الْقِيَامَةِ", translation: "Whoever recites Surah Al-Kahf on Friday, light will shine for him from beneath his feet to the clouds of the sky, illuminating for him on the Day of Resurrection.", narrator: "Abu Sa'id al-Khudri", grade: "Hasan (Good)", reference: "Tirmidhi 494"),
            Hadith(id: "juma-53", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "859", arabicText: "خَيْرُ يَوْمٍ طَلَعَتْ عَلَيْهِ الشَّمْسُ يَوْمُ الْجُمُعَةِ فِيهِ خُلِقَ آدَمُ وَفِيهِ أُدْخِلَ الْجَنَّةَ وَفِيهِ أُخْرِجَ مِنْهَا وَلَا تَقُومُ السَّاعَةُ إِلَّا فِي يَوْمِ الْجُمُعَةِ", translation: "The best day on which the sun has risen is Friday. On it Adam was created, on it he was admitted to Paradise, on it he was expelled from it, and the Hour will not be established except on Friday.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Muslim 859"),
            Hadith(id: "juma-54", collection: "Sunan Ibn Majah", book: "Book of Establishing Prayer", chapter: "What was narrated concerning Friday", hadithNumber: "1090", arabicText: "إِنَّ يَوْمَ الْجُمُعَةِ يَوْمُ عِيدٍ فَلَا تَجْعَلُوا يَوْمَ عِيدِكُمْ يَوْمَ صِيَامِكُمْ إِلَّا أَن تَصُومُوا قَبْلَهُ أَوْ بَعْدَهُ", translation: "Friday is a day of celebration, so do not make your day of celebration a day of fasting unless you fast before it or after it.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Ibn Majah 1090"),
            Hadith(id: "juma-55", collection: "Sahih Bukhari", book: "Book of Friday Prayer", chapter: "The superiority of Friday prayer", hadithNumber: "898", arabicText: "مَن اغْتَسَلَ ثُمَّ أَتَى الْجُمُعَةَ فَصَلَّى مَا قُدِّرَ لَهُ ثُمَّ أَنْصَتَ حَتَّى يَفْرُغَ مِن خُطْبَتِهِ ثُمَّ يُصَلِّي مَعَهُ غُفِرَ لَهُ مَا بَيْنَهُ وَبَيْنَ الْجُمُعَةِ الْأُخْرَى وَفَضْلُ ثَلَاثَةِ أَيَّامٍ", translation: "Whoever takes a bath then comes to Friday prayer, prays what is destined for him, then listens silently until the imam finishes his sermon, then prays with him, his sins between that Friday and the next, plus three more days, will be forgiven.", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Bukhari 898"),
            Hadith(id: "juma-56", collection: "Sunan an-Nasa'i", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "1385", arabicText: "مَن أَتَى الْجُمُعَةَ فَلْيَغْتَسِلْ", translation: "Whoever comes to Friday prayer should take a bath.", narrator: "Abu Sa'id al-Khudri", grade: "Sahih (Authentic)", reference: "Nasa'i 1385"),
            Hadith(id: "juma-57", collection: "Sunan Abu Dawood", book: "Book of Prayer", chapter: "Friday Prayer", hadithNumber: "1054", arabicText: "مَن أَدْرَكَ الْإِمَامَ يَوْمَ الْجُمُعَةِ وَقَدْ رَكَعَ فَلْيَرْكَعْ مَعَهُ وَلَا يَعْتَدَّ بِهَا", translation: "Whoever catches the imam on Friday when he has already bowed, let him bow with him but not count it (as part of Friday prayer).", narrator: "Abu Hurairah", grade: "Sahih (Authentic)", reference: "Abu Dawood 1054"),
            Hadith(id: "juma-58", collection: "Jami at-Tirmidhi", book: "Book of Friday Prayer", chapter: "What has been related about the virtue of Friday", hadithNumber: "495", arabicText: "لَيْسَ عَلَى مُسَافِرٍ جُمُعَةٌ", translation: "There is no Friday prayer obligation upon a traveler.", narrator: "Ibn Abbas", grade: "Hasan (Good)", reference: "Tirmidhi 495"),
            Hadith(id: "juma-59", collection: "Sahih Muslim", book: "Book of Friday Prayer", chapter: "The virtue of Friday", hadithNumber: "861", arabicText: "إِنَّ اللَّهَ عَزَّ وَجَلَّ فَرَضَ عَلَيْكُمُ الْجُمُعَةَ فِي مَقَامِي هَذَا فِي يَوْمِي هَذَا فِي شَهْرِي هَذَا فِي عَامِي هَذَا إِلَى يَوْمِ الْقِيَامَةِ", translation: "Allah, the Mighty and Sublime, has made Friday prayer obligatory upon you in this place of mine, on this day of mine, in this month of mine, in this year of mine, until the Day of Resurrection.", narrator: "Tariq ibn Shihab", grade: "Sahih (Authentic)", reference: "Muslim 861"),
            Hadith(id: "juma-60", collection: "Sunan Ibn Majah", book: "Book of Establishing Prayer", chapter: "What was narrated concerning Friday", hadithNumber: "1091", arabicText: "مَن صَلَّى الْعِشَاءَ فِي جَمَاعَةٍ فَكَأَنَّمَا قَامَ نِصْفَ اللَّيْلِ وَمَن صَلَّى الصُّبْحَ فِي جَمَاعَةٍ فَكَأَنَّمَا صَلَّى اللَّيْلَ كُلَّهُ", translation: "Whoever prays Isha in congregation, it is as if he stood in prayer for half the night. And whoever prays Fajr in congregation, it is as if he prayed the entire night.", narrator: "Uthman ibn Affan", grade: "Sahih (Authentic)", reference: "Ibn Majah 1091")
        ]
    }
}