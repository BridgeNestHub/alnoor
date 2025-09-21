//
//  IslamicGuideModels.swift
//  Islamic Prayer Tools
//

import Foundation

struct IslamicGuideCategory: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let color: String
    let items: [IslamicGuideItem]
}

struct IslamicGuideItem: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let content: GuideContent
}

struct GuideContent {
    let sections: [ContentSection]
}

struct ContentSection: Identifiable {
    let id = UUID()
    let title: String?
    let content: [ContentBlock]
}

enum ContentBlock {
    case text(String)
    case arabicText(ArabicTextBlock)
    case bulletPoints([String])
    case steps([StepBlock])
    case quote(String, String)
}

struct ArabicTextBlock {
    let arabic: String
    let transliteration: String?
    let translation: String
}

struct StepBlock {
    let number: Int
    let title: String
    let description: String
    let arabicText: ArabicTextBlock?
}

class IslamicGuideData {
    static let shared = IslamicGuideData()
    
    private init() {}
    
    lazy var categories: [IslamicGuideCategory] = [
        createCoreBeliefsCategory(),
        createPrayerCategory(),
        createSupplicationsCategory()
    ]
    
    private func createCoreBeliefsCategory() -> IslamicGuideCategory {
        return IslamicGuideCategory(
            title: "Core Beliefs (Aqidah)",
            icon: "heart.fill",
            color: "blue",
            items: [
                IslamicGuideItem(
                    title: "Foundations of Islam",
                    icon: "building.columns.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: nil, content: [
                            .text("Islam is built upon three fundamental pillars:"),
                            .text("**1. Tawheed (التوحيد) - The Oneness of Allah**"),
                            .text("The belief that Allah is One, without partners or equals."),
                            .arabicText(ArabicTextBlock(
                                arabic: "لَا إِلَهَ إِلَّا اللَّهُ",
                                transliteration: "La ilaha illa Allah",
                                translation: "There is no god but Allah"
                            )),
                            .text("**2. Prophethood (النبوة)**"),
                            .text("Belief in all prophets, with Muhammad ﷺ as the final messenger."),
                            .text("**3. The Hereafter (الآخرة)**"),
                            .text("Belief in life after death and the Day of Judgment."),
                            .bulletPoints([
                                "These beliefs shape every aspect of a Muslim's life",
                                "They provide meaning and purpose to existence",
                                "They guide moral and ethical decisions"
                            ])
                        ])
                    ])
                ),
                
                IslamicGuideItem(
                    title: "The Pillars of Islam",
                    icon: "building.2.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: "The Five Pillars", content: [
                            .text("**1. Shahada (الشهادة) - Declaration of Faith**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللَّهِ",
                                transliteration: "Ashhadu an la ilaha illa Allah wa ashhadu anna Muhammadan rasul Allah",
                                translation: "I bear witness that there is no god but Allah, and Muhammad is His messenger"
                            )),
                            .text("**2. Salah (الصلاة) - Prayer**"),
                            .text("Five daily prayers at specific times."),
                            .text("**3. Zakat (الزكاة) - Charity**"),
                            .text("Obligatory charity, typically 2.5% of wealth annually."),
                            .text("**4. Sawm (الصوم) - Fasting**"),
                            .text("Fasting during Ramadan from dawn to sunset."),
                            .text("**5. Hajj (الحج) - Pilgrimage**"),
                            .text("Pilgrimage to Mecca once in a lifetime for those able.")
                        ])
                    ])
                ),
                
                IslamicGuideItem(
                    title: "Roots of Faith (Iman)",
                    icon: "tree.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: "The Six Articles of Faith", content: [
                            .bulletPoints([
                                "**Belief in Allah** - The One and Only God",
                                "**Belief in Angels** - Created from light to serve Allah",
                                "**Belief in Books** - Divine scriptures revealed to prophets",
                                "**Belief in Prophets** - Messengers sent to guide humanity",
                                "**Belief in the Day of Judgment** - When all will be accountable",
                                "**Belief in Qadr** - Divine decree and predestination"
                            ])
                        ])
                    ])
                ),
                
                IslamicGuideItem(
                    title: "What is Islam?",
                    icon: "questionmark.circle.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: nil, content: [
                            .text("**Islam** means complete submission to Allah and finding peace through this submission."),
                            .bulletPoints([
                                "Worship Allah alone without partners",
                                "Follow the guidance of Prophet Muhammad ﷺ",
                                "Live a life of righteousness and good deeds",
                                "Treat all people with justice and kindness"
                            ]),
                            .arabicText(ArabicTextBlock(
                                arabic: "وَمَا خَلَقْتُ الْجِنَّ وَالْإِنسَ إِلَّا لِيَعْبُدُونِ",
                                transliteration: "Wa ma khalaqtu al-jinna wal-insa illa liya'budun",
                                translation: "I did not create jinn and mankind except to worship Me"
                            )),
                            .quote("Quran 51:56", "")
                        ])
                    ])
                ),
                
                IslamicGuideItem(
                    title: "Starting Your Journey",
                    icon: "figure.walk",
                    content: GuideContent(sections: [
                        ContentSection(title: "Begin with Small Steps", content: [
                            .text("Allah loves consistency, even if it's small."),
                            .steps([
                                StepBlock(number: 1, title: "Learn the Basics", description: "Understand Tawheed and the Five Pillars", arabicText: nil),
                                StepBlock(number: 2, title: "Begin Praying Salah", description: "Start praying the salah on time. If you can, pray at the masjid with your Muslim brothers and sisters", arabicText: nil),
                                StepBlock(number: 3, title: "Read the Quran", description: "Even a few verses daily brings blessings", arabicText: nil),
                                StepBlock(number: 4, title: "Make Dhikr", description: "Remember Allah throughout your day", arabicText: nil)
                            ]),
                            .bulletPoints([
                                "Allah is Most Merciful and Forgiving",
                                "Every small good deed counts",
                                "Consistency is better than intensity"
                            ])
                        ]),
                        ContentSection(title: "Connect with Your Community", content: [
                            .text("**Visit Your Local Masjid**"),
                            .text("Your nearby masjid is a place of peace and learning. Your Muslim brothers and sisters are welcoming and love to help newcomers on their journey."),
                            .bulletPoints([
                                "Attend Friday prayers (Jumu'ah)",
                                "Join Islamic classes and study circles",
                                "Participate in community events",
                                "Ask questions - everyone was once a beginner"
                            ]),
                            .text("**You're Not Alone**"),
                            .text("If you need any help, if you have any questions about Islam, prayer, or anything else - you can reach out to us, or you can reach out to your local Muslim community. We are more than happy to help you throughout your journey."),
                            .bulletPoints([
                                "The Muslim community is your extended family",
                                "No question is too small or too basic",
                                "Everyone wants to see you succeed",
                                "Take your time - Islam is a lifelong journey"
                            ])
                        ])
                    ])
                )
            ]
        )
    }
    
    private func createPrayerCategory() -> IslamicGuideCategory {
        return IslamicGuideCategory(
            title: "Prayer (Salah)",
            icon: "hands.and.sparkles.fill",
            color: "green",
            items: [
                IslamicGuideItem(
                    title: "Requirements to Pray",
                    icon: "checkmark.circle.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: "Prerequisites for Prayer", content: [
                            .text("**1. Niyyah (النية) - Intention**"),
                            .text("Make sincere intention to pray for Allah's sake."),
                            .text("**2. Purity (الطهارة)**"),
                            .bulletPoints([
                                "Perform Wudhu (ablution) or Ghusl if needed",
                                "Ensure body and clothes are clean",
                                "Prayer place should be clean"
                            ]),
                            .text("**3. Proper Clothing**"),
                            .bulletPoints([
                                "Men: Cover from navel to knees (minimum)",
                                "Women: Cover entire body except face and hands"
                            ]),
                            .text("**4. Facing Qibla**"),
                            .text("Face the direction of Kaaba in Mecca."),
                            .text("**5. Correct Time**"),
                            .text("Pray within designated time for each prayer.")
                        ])
                    ])
                ),
                
                IslamicGuideItem(
                    title: "How to Prepare for Wudhu",
                    icon: "drop.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: "Step-by-Step Wudhu Guide", content: [
                            .arabicText(ArabicTextBlock(
                                arabic: "بِسْمِ اللَّهِ",
                                transliteration: "Bismillah",
                                translation: "In the name of Allah"
                            )),
                            .steps([
                                StepBlock(number: 1, title: "Wash Hands", description: "Wash both hands up to wrists three times", arabicText: nil),
                                StepBlock(number: 2, title: "Rinse Mouth", description: "Rinse mouth three times", arabicText: nil),
                                StepBlock(number: 3, title: "Clean Nose", description: "Sniff water into nostrils three times", arabicText: nil),
                                StepBlock(number: 4, title: "Wash Face", description: "Wash entire face three times", arabicText: nil),
                                StepBlock(number: 5, title: "Wash Arms", description: "Right arm, then left up to elbows", arabicText: nil),
                                StepBlock(number: 6, title: "Wipe Head", description: "Wipe over head once with wet hands", arabicText: nil),
                                StepBlock(number: 7, title: "Wash Feet", description: "Right foot, then left up to ankles", arabicText: nil)
                            ])
                        ])
                    ])
                ),
                
                IslamicGuideItem(
                    title: "Complete Prayer Guide",
                    icon: "clock.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: "Prayer Times and Rak'ahs", content: [
                            .bulletPoints([
                                "**Fajr** - Dawn prayer: 2 Rak'ahs",
                                "**Dhuhr** - Midday prayer: 4 Rak'ahs",
                                "**Asr** - Afternoon prayer: 4 Rak'ahs",
                                "**Maghrib** - Sunset prayer: 3 Rak'ahs",
                                "**Isha** - Night prayer: 4 Rak'ahs"
                            ]),
                            .text("**Benefits of Regular Prayer:**"),
                            .bulletPoints([
                                "Direct connection with Allah",
                                "Spiritual purification and peace",
                                "Structure in daily life",
                                "Community bonding"
                            ])
                        ]),
                        ContentSection(title: "Prayer Times Explained", content: [
                            .text("**Fajr (Dawn Prayer)**"),
                            .bulletPoints(["Time: From true dawn until sunrise", "Rak'ahs: 2 obligatory"]),
                            .text("**Dhuhr (Midday Prayer)**"),
                            .bulletPoints(["Time: After sun passes zenith until Asr", "Rak'ahs: 4 obligatory"]),
                            .text("**Asr (Afternoon Prayer)**"),
                            .bulletPoints(["Time: When shadow equals object length", "Rak'ahs: 4 obligatory"]),
                            .text("**Maghrib (Sunset Prayer)**"),
                            .bulletPoints(["Time: Immediately after sunset", "Rak'ahs: 3 obligatory"]),
                            .text("**Isha (Night Prayer)**"),
                            .bulletPoints(["Time: After twilight until midnight", "Rak'ahs: 4 obligatory"])
                        ]),
                        ContentSection(title: "Recommended Additional Prayers", content: [
                            .text("**Sunnah Mu'akkadah (Emphasized):**"),
                            .bulletPoints([
                                "2 Rak'ahs before Fajr",
                                "4 before Dhuhr, 2 after",
                                "2 after Maghrib",
                                "2 after Isha"
                            ]),
                            .text("**Other Recommended:**"),
                            .bulletPoints([
                                "Tahajjud (Night Prayer) - 2-8 Rak'ahs",
                                "Duha (Forenoon) - 2-8 Rak'ahs",
                                "Witr - 1 or 3 Rak'ahs after Isha"
                            ])
                        ])
                    ])
                ),
                
IslamicGuideItem(
                    title: "Salah Step-by-Step",
                    icon: "figure.stand",
                    content: GuideContent(sections: [
                        ContentSection(title: "Before You Begin", content: [
                            .text("**Essential Requirements:**"),
                            .bulletPoints([
                                "Perform Wudhu (ablution)",
                                "Face the Qibla (direction of Kaaba)",
                                "Make intention (Niyyah) in your heart",
                                "Ensure clean body, clothes, and place"
                            ])
                        ]),
                        ContentSection(title: "Opening the Prayer", content: [
                            .steps([
                                StepBlock(
                                    number: 1,
                                    title: "Takbir al-Ihram (Opening Takbir)",
                                    description: "Stand facing Qibla, raise hands to ears and say:",
                                    arabicText: ArabicTextBlock(
                                        arabic: "اللَّهُ أَكْبَرُ",
                                        transliteration: "Allahu Akbar",
                                        translation: "Allah is the Greatest"
                                    )
                                ),
                                StepBlock(
                                    number: 2,
                                    title: "Qiyam (Standing Position)",
                                    description: "Place right hand over left on chest, recite opening dua:",
                                    arabicText: ArabicTextBlock(
                                        arabic: "سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ",
                                        transliteration: "Subhanaka Allahumma wa bihamdik",
                                        translation: "Glory be to You, O Allah, and praise be to You"
                                    )
                                ),
                                StepBlock(
                                    number: 3,
                                    title: "Recite Al-Fatiha",
                                    description: "Recite the opening chapter of the Quran:",
                                    arabicText: ArabicTextBlock(
                                        arabic: "بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ الرَّحْمَنِ الرَّحِيمِ مَالِكِ يَوْمِ الدِّينِ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ",
                                        transliteration: "Bismillahir-Rahmanir-Raheem. Alhamdu lillahi rabbil alameen. Ar-Rahmanir-Raheem. Maliki yawmid-deen. Iyyaka na'budu wa iyyaka nasta'een. Ihdinassiratal mustaqeem. Siratal ladhina an'amta alayhim ghayril maghdubi alayhim wa lad-dalleen",
                                        translation: "In the name of Allah, Most Gracious, Most Merciful. All praise to Allah, Lord of the worlds. The Most Gracious, Most Merciful. Master of the Day of Judgment. You alone we worship, You alone we ask for help. Guide us to the straight path. The path of those You have blessed, not of those who have incurred Your wrath, nor of those who have gone astray"
                                    )
                                )
                            ])
                        ]),
                        ContentSection(title: "Complete One Rak'ah", content: [
                            .steps([
                                StepBlock(
                                    number: 4,
                                    title: "Ruku (Bowing)",
                                    description: "Say Allahu Akbar, bow with hands on knees, back straight:",
                                    arabicText: ArabicTextBlock(
                                        arabic: "سُبْحَانَ رَبِّيَ الْعَظِيمِ",
                                        transliteration: "Subhana Rabbiyal Azeem",
                                        translation: "Glory be to my Lord, the Most Great"
                                    )
                                ),
                                StepBlock(
                                    number: 5,
                                    title: "I'tidal (Rising from Ruku)",
                                    description: "Stand straight and say:",
                                    arabicText: ArabicTextBlock(
                                        arabic: "سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ رَبَّنَا وَلَكَ الْحَمْدُ",
                                        transliteration: "Sami'a Allahu liman hamidah, Rabbana wa lakal hamd",
                                        translation: "Allah hears those who praise Him, Our Lord, to You is all praise"
                                    )
                                ),
                                StepBlock(
                                    number: 6,
                                    title: "First Sujood (Prostration)",
                                    description: "Say Allahu Akbar, prostrate with forehead, nose, palms, knees, and toes touching ground:",
                                    arabicText: ArabicTextBlock(
                                        arabic: "سُبْحَانَ رَبِّيَ الْأَعْلَى",
                                        transliteration: "Subhana Rabbiyal A'la",
                                        translation: "Glory be to my Lord, the Most High"
                                    )
                                ),
                                StepBlock(
                                    number: 7,
                                    title: "Jalsa (Sitting Between Prostrations)",
                                    description: "Sit briefly between the two prostrations:",
                                    arabicText: ArabicTextBlock(
                                        arabic: "رَبِّ اغْفِرْ لِي",
                                        transliteration: "Rabbi ghfir li",
                                        translation: "My Lord, forgive me"
                                    )
                                ),
                                StepBlock(
                                    number: 8,
                                    title: "Second Sujood",
                                    description: "Say Allahu Akbar, prostrate again:",
                                    arabicText: ArabicTextBlock(
                                        arabic: "سُبْحَانَ رَبِّيَ الْأَعْلَى",
                                        transliteration: "Subhana Rabbiyal A'la",
                                        translation: "Glory be to my Lord, the Most High"
                                    )
                                )
                            ])
                        ]),
                        ContentSection(title: "Completing the Prayer", content: [
                            .text("**After 2nd Rak'ah (and final Rak'ah), sit for Tashahhud:**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ، السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ، السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ",
                                transliteration: "At-tahiyyatu lillahi was-salawatu wat-tayyibat. As-salamu 'alayka ayyuhan-nabiyyu wa rahmatullahi wa barakatuh. As-salamu 'alayna wa 'ala 'ibadillahis-salihin. Ashhadu an la ilaha illa Allah wa ashhadu anna Muhammadan 'abduhu wa rasuluh",
                                translation: "All greetings, prayers and pure words are for Allah. Peace be upon you, O Prophet, and Allah's mercy and blessings. Peace be upon us and upon the righteous servants of Allah. I bear witness that there is no god but Allah, and Muhammad is His servant and messenger"
                            )),
                            .text("**Tasleem (Ending Prayer):**"),
                            .text("Turn head right, then left, saying each time:"),
                            .arabicText(ArabicTextBlock(
                                arabic: "السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ",
                                transliteration: "As-salamu alaykum wa rahmatullah",
                                translation: "Peace be upon you and Allah's mercy"
                            ))
                        ]),
                        ContentSection(title: "Prayer Structure by Number of Rak'ahs", content: [
                            .bulletPoints([
                                "**Fajr: 2 Rak'ahs** - Tashahhud after 2nd, then Tasleem",
                                "**Dhuhr: 4 Rak'ahs** - Tashahhud after 2nd, continue 3rd-4th, final Tashahhud, Tasleem",
                                "**Asr: 4 Rak'ahs** - Same as Dhuhr",
                                "**Maghrib: 3 Rak'ahs** - Tashahhud after 2nd, continue 3rd, final Tashahhud, Tasleem",
                                "**Isha: 4 Rak'ahs** - Same as Dhuhr and Asr"
                            ])
                        ])
                    ])
                ),
                
IslamicGuideItem(
                    title: "Purity & Ghusl",
                    icon: "sparkles",
                    content: GuideContent(sections: [
                        ContentSection(title: "Physical and Spiritual Cleanliness", content: [
                            .text("**When Ghusl is Required:**"),
                            .bulletPoints([
                                "After intimate relations",
                                "After menstruation",
                                "After nocturnal emission",
                                "Upon accepting Islam"
                            ]),
                            .text("**How to Perform Ghusl:**"),
                            .steps([
                                StepBlock(number: 1, title: "Intention", description: "Make intention for purification", arabicText: nil),
                                StepBlock(number: 2, title: "Perform Wudhu", description: "Complete ablution as normal", arabicText: nil),
                                StepBlock(number: 3, title: "Pour Water Over Head", description: "Three times, reaching hair roots", arabicText: nil),
                                StepBlock(number: 4, title: "Wash Body", description: "Right side, then left side completely", arabicText: nil)
                            ])
                        ])
                    ])
                ),
                

            ]
        )
    }
    
    private func createSupplicationsCategory() -> IslamicGuideCategory {
        return IslamicGuideCategory(
            title: "Supplications (Duas)",
            icon: "hands.clap.fill",
            color: "purple",
            items: [
                IslamicGuideItem(
                    title: "Dhikr & Dua",
                    icon: "heart.text.square.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: "The Importance of Remembrance", content: [
                            .text("**Dhikr** means remembrance of Allah, **Dua** means supplication."),
                            .arabicText(ArabicTextBlock(
                                arabic: "وَاذْكُرُوا اللَّهَ كَثِيرًا لَعَلَّكُمْ تُفْلِحُونَ",
                                transliteration: "Wadhkuru Allaha kathiran la'allakum tuflihun",
                                translation: "Remember Allah often that you may succeed"
                            )),
                            .text("**Essential Daily Dhikr:**"),
                            .bulletPoints([
                                "SubhanAllah (Glory be to Allah) - 33 times",
                                "Alhamdulillah (All praise to Allah) - 33 times",
                                "Allahu Akbar (Allah is Greatest) - 34 times"
                            ])
                        ])
                    ])
                ),
                
                IslamicGuideItem(
                    title: "Daily & Situational Duas",
                    icon: "sun.and.horizon.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: "Morning Duas", content: [
                            .text("**Upon Waking Up:**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا",
                                transliteration: "Alhamdu lillahil-ladhi ahyana ba'da ma amatana",
                                translation: "All praise to Allah who gave us life after death"
                            )),
                            .text("**Before Eating:**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "بِسْمِ اللَّهِ",
                                transliteration: "Bismillah",
                                translation: "In the name of Allah"
                            )),
                            .text("**When Leaving Home:**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ",
                                transliteration: "Bismillah, tawakkaltu 'ala Allah",
                                translation: "In the name of Allah, I trust in Allah"
                            ))
                        ])
                    ])
                ),
                

                IslamicGuideItem(
                    title: "Supplications & Remembrances",
                    icon: "book.pages.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: "Essential Dhikr Collection", content: [
                            .arabicText(ArabicTextBlock(
                                arabic: "سُبْحَانَ اللَّهِ",
                                transliteration: "SubhanAllah",
                                translation: "Glory be to Allah"
                            )),
                            .arabicText(ArabicTextBlock(
                                arabic: "الْحَمْدُ لِلَّهِ",
                                transliteration: "Alhamdulillah",
                                translation: "All praise is due to Allah"
                            )),
                            .arabicText(ArabicTextBlock(
                                arabic: "اللَّهُ أَكْبَرُ",
                                transliteration: "Allahu Akbar",
                                translation: "Allah is the Greatest"
                            )),
                            .arabicText(ArabicTextBlock(
                                arabic: "أَسْتَغْفِرُ اللَّهَ",
                                transliteration: "Astaghfirullah",
                                translation: "I seek forgiveness from Allah"
                            ))
                        ])
                    ])
                ),
                
                IslamicGuideItem(
                    title: "Duas for Every Moment",
                    icon: "clock.badge.checkmark.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: "Categorized Supplications", content: [
                            .text("**For Stress and Anxiety:**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ",
                                transliteration: "Allahumma inni a'udhu bika minal-hammi wal-hazan",
                                translation: "O Allah, I seek refuge in You from worry and grief"
                            )),
                            .text("**For Gratitude:**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ",
                                transliteration: "Allahumma a'inni 'ala dhikrika wa shukrik",
                                translation: "O Allah, help me to remember and thank You"
                            )),
                            .text("**For Guidance:**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "اللَّهُمَّ اهْدِنِي فِيمَنْ هَدَيْتَ",
                                transliteration: "Allahumma hdini fiman hadayt",
                                translation: "O Allah, guide me among those You have guided"
                            ))
                        ])
                    ])
                ),
                
IslamicGuideItem(
                    title: "Attahiyat (Tashahhud)",
                    icon: "text.quote",
                    content: GuideContent(sections: [
                        ContentSection(title: "The Complete Tashahhud", content: [
                            .text("**Recited during sitting position in prayer:**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ، السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ، السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ",
                                transliteration: "At-tahiyyatu lillahi was-salawatu wat-tayyibat. As-salamu 'alayka ayyuhan-nabiyyu wa rahmatullahi wa barakatuh. As-salamu 'alayna wa 'ala 'ibadillahis-salihin. Ashhadu an la ilaha illa Allah wa ashhadu anna Muhammadan 'abduhu wa rasuluh",
                                translation: "All greetings, prayers and pure words are for Allah. Peace be upon you, O Prophet, and Allah's mercy and blessings. Peace be upon us and upon the righteous servants of Allah. I bear witness that there is no god but Allah, and Muhammad is His servant and messenger"
                            ))
                        ])
                    ])
                ),
                
                IslamicGuideItem(
                    title: "Morning & Evening Adhkar",
                    icon: "sunrise.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: "Daily Remembrance", content: [
                            .text("**Morning Adhkar (after Fajr):**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ",
                                transliteration: "Asbahna wa asbahal-mulku lillah",
                                translation: "We have reached the morning and with it Allah's dominion"
                            )),
                            .text("**Evening Adhkar (after Asr):**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ",
                                transliteration: "Amsayna wa amsal-mulku lillah",
                                translation: "We have reached the evening and with it Allah's dominion"
                            ))
                        ])
                    ])
                ),
                
                IslamicGuideItem(
                    title: "Istighfar (Seeking Forgiveness)",
                    icon: "heart.circle.fill",
                    content: GuideContent(sections: [
                        ContentSection(title: "The Master of Istighfar", content: [
                            .text("**Sayyid al-Istighfar (Best form of seeking forgiveness):**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ خَلَقْتَنِي وَأَنَا عَبْدُكَ",
                                transliteration: "Allahumma anta rabbi la ilaha illa ant, khalaqtani wa ana abduk",
                                translation: "O Allah, You are my Lord, there is no god but You. You created me and I am Your servant"
                            )),
                            .text("**Simple Istighfar:**"),
                            .arabicText(ArabicTextBlock(
                                arabic: "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ",
                                transliteration: "Astaghfirullaha al-azeem alladhi la ilaha illa huwa al-hayyu al-qayyumu wa atubu ilayh",
                                translation: "I seek forgiveness from Allah the Mighty, whom there is no god but He, the Living, the Eternal, and I repent to Him"
                            ))
                        ])
                    ])
                )
            ]
        )
    }
    
    // MARK: - Additional subcontent methods can be added here for Core Beliefs and other categories
    
    private func addMoreCoreBeliefsContent() -> [IslamicGuideItem] {
        return [
            IslamicGuideItem(
                title: "Names of Allah (Asma ul-Husna)",
                icon: "star.fill",
                content: GuideContent(sections: [
                    ContentSection(title: "The 99 Beautiful Names", content: [
                        .text("**Some of Allah's Beautiful Names:**"),
                        .bulletPoints([
                            "Ar-Rahman (The Most Merciful)",
                            "Ar-Raheem (The Most Compassionate)",
                            "Al-Malik (The King)",
                            "As-Sabur (The Patient)",
                            "Al-Ghafur (The Forgiving)"
                        ]),
                        .arabicText(ArabicTextBlock(
                            arabic: "وَلِلَّهِ الْأَسْمَاءُ الْحُسْنَى فَادْعُوهُ بِهَا",
                            transliteration: "Wa lillahil-asmaa ul-husna fad'uhu biha",
                            translation: "And to Allah belong the most beautiful names, so invoke Him by them"
                        ))
                    ])
                ])
            )
        ]
    }
}