import Foundation

// MARK: - Translation Models
struct Translation: Codable, Identifiable, Hashable {
    let id: Int
    let name: String
    let authorName: String
    let slug: String
    let languageName: String
    let languageCode: String
    
    enum CodingKeys: String, CodingKey {
        case id, name, slug
        case authorName = "author_name"
        case languageName = "language_name"
        case languageCode = "language_code"
    }
}

struct TranslationText: Codable {
    let resourceId: Int
    let text: String
    
    enum CodingKeys: String, CodingKey {
        case resourceId = "resource_id"
        case text
    }
}

// MARK: - API Response Models
struct TranslationsResponse: Codable {
    let translations: [Translation]
}

struct VersesWithTranslationsResponse: Codable {
    let verses: [VerseWithTranslations]
}

struct VerseWithTranslations: Codable {
    let id: Int
    let verseNumber: Int
    let textUthmani: String
    let translations: [TranslationText]
    
    enum CodingKeys: String, CodingKey {
        case id
        case verseNumber = "verse_number"
        case textUthmani = "text_uthmani"
        case translations
    }
}

// MARK: - Predefined Popular Translations
extension Translation {
    static let popularTranslations: [Translation] = [
        // English
        Translation(id: 20, name: "Sahih International", authorName: "Sahih International", slug: "sahih_international", languageName: "English", languageCode: "en"),
        Translation(id: 131, name: "Dr. Mustafa Khattab, the Clear Quran", authorName: "Dr. Mustafa Khattab", slug: "clear_quran", languageName: "English", languageCode: "en"),
        Translation(id: 85, name: "Pickthall", authorName: "Mohammed Marmaduke William Pickthall", slug: "pickthall", languageName: "English", languageCode: "en"),
        Translation(id: 84, name: "Yusuf Ali", authorName: "Abdullah Yusuf Ali", slug: "yusuf_ali", languageName: "English", languageCode: "en"),
        
        // Arabic
        Translation(id: 33, name: "Tafsir Ibn Kathir", authorName: "Ibn Kathir", slug: "ibn_kathir", languageName: "Arabic", languageCode: "ar"),
        
        // French
        Translation(id: 31, name: "French Translation", authorName: "Muhammad Hamidullah", slug: "french_hamidullah", languageName: "French", languageCode: "fr"),
        
        // Spanish
        Translation(id: 83, name: "Spanish Translation", authorName: "Julio Cortes", slug: "spanish_cortes", languageName: "Spanish", languageCode: "es"),
        
        // German
        Translation(id: 27, name: "German Translation", authorName: "Frank Bubenheim and Nadeem Elyas", slug: "german_bubenheim", languageName: "German", languageCode: "de"),
        
        // Turkish
        Translation(id: 77, name: "Turkish Translation", authorName: "Diyanet İşleri", slug: "turkish_diyanet", languageName: "Turkish", languageCode: "tr"),
        
        // Urdu
        Translation(id: 97, name: "Urdu Translation", authorName: "Maulana Fateh Muhammad Jalandhry", slug: "urdu_jalandhry", languageName: "Urdu", languageCode: "ur"),
        
        // Indonesian
        Translation(id: 33, name: "Indonesian Translation", authorName: "Indonesian Ministry of Religious Affairs", slug: "indonesian_ministry", languageName: "Indonesian", languageCode: "id"),
        
        // Malay
        Translation(id: 39, name: "Malay Translation", authorName: "Abdullah Muhammad Basmeih", slug: "malay_basmeih", languageName: "Malay", languageCode: "ms"),
        
        // Russian
        Translation(id: 79, name: "Russian Translation", authorName: "Elmir Kuliev", slug: "russian_kuliev", languageName: "Russian", languageCode: "ru"),
        
        // Chinese
        Translation(id: 56, name: "Chinese Translation", authorName: "Ma Jian", slug: "chinese_ma_jian", languageName: "Chinese", languageCode: "zh"),
        
        // Bengali
        Translation(id: 161, name: "Bengali Translation", authorName: "Muhiuddin Khan", slug: "bengali_muhiuddin", languageName: "Bengali", languageCode: "bn"),
        
        // Persian/Farsi
        Translation(id: 35, name: "Persian Translation", authorName: "Hussain Ansarian", slug: "persian_ansarian", languageName: "Persian", languageCode: "fa"),
        
        // Hindi
        Translation(id: 122, name: "Hindi Translation", authorName: "Suhel Farooq Khan and Saifur Rahman Nadwi", slug: "hindi_farooq", languageName: "Hindi", languageCode: "hi"),
        
        // Italian
        Translation(id: 153, name: "Italian Translation", authorName: "Hamza Roberto Piccardo", slug: "italian_piccardo", languageName: "Italian", languageCode: "it"),
        
        // Dutch
        Translation(id: 144, name: "Dutch Translation", authorName: "Salomo Keyzer", slug: "dutch_keyzer", languageName: "Dutch", languageCode: "nl"),
        
        // Portuguese
        Translation(id: 103, name: "Portuguese Translation", authorName: "Samir El-Hayek", slug: "portuguese_elhayek", languageName: "Portuguese", languageCode: "pt"),
        
        // Amharic
        Translation(id: 87, name: "Amharic Translation", authorName: "Sadiq and Sani", slug: "amharic_sadiq_sani", languageName: "Amharic", languageCode: "am"),
        
        // Oromo
        Translation(id: 111, name: "Oromo Translation", authorName: "Ghali Apapur Apaghuna", slug: "oromo_ghali_apapur", languageName: "Oromo", languageCode: "om"),
        
        // Somali
        Translation(id: 46, name: "Somali Translation", authorName: "Mahmud Muhammad Abduh", slug: "so-mahmud-abduh", languageName: "Somali", languageCode: "so")
    ]
    
    static var defaultTranslation: Translation {
        popularTranslations.first { $0.id == 20 } ?? popularTranslations[0] // Sahih International English
    }
    
    static let maxTranslationsLimit = 3
}