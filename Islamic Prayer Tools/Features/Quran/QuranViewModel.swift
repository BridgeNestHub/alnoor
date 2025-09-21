import Foundation
import AVFoundation
import Combine

class QuranViewModel: NSObject, ObservableObject {
    @Published var surahs: [Surah] = []
    @Published var ayahs: [Ayah] = []
    @Published var featuredVerses: [QuranVerse] = []
    @Published var searchResults: [QuranVerse] = []
    @Published var reciters: [Reciter] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isPlaying = false
    @Published var currentAyahIndex = 0
    @Published var playbackSpeed: Float = 1.0
    @Published var displayMode: DisplayMode = .continuous
    @Published var listMode: ListMode = .surah
    @Published var juzzes: [Juzz] = []
    @Published var searchText = ""
    @Published var autoPlayEnabled = true
    @Published var availableTranslations: [Translation] = Translation.popularTranslations
    @Published var selectedTranslations: [Translation] = [Translation.defaultTranslation]
    @Published var primaryTranslation: Translation = Translation.defaultTranslation
    
    enum ListMode: String, CaseIterable {
        case surah = "Surah"
        case juzz = "Juzz"
    }
    
    private var audioPlayer: AVAudioPlayer?
    private var audioPreloader = AudioPreloader()
    private var cancellables = Set<AnyCancellable>()
    private var currentSurah: Surah?
    private var currentReciter: Reciter?
    
    enum DisplayMode: String, CaseIterable {
        case continuous = "Reading"
        case verseByVerse = "Verse by Verse"
    }
    
    override init() {
        super.init()
        setupAudioSession()
        loadReciters()
        loadJuzzes()
        loadSurahs()
        loadUserPreferences()
    }
    
    func addTranslation(_ translation: Translation) {
        if !selectedTranslations.contains(where: { $0.id == translation.id }) {
            if selectedTranslations.count >= Translation.maxTranslationsLimit {
                selectedTranslations.removeFirst()
            }
            selectedTranslations.append(translation)
            saveUserPreferences()
            if let currentSurah = currentSurah {
                loadAyahs(for: currentSurah)
            }
        }
    }
    
    func removeTranslation(_ translation: Translation) {
        selectedTranslations.removeAll { $0.id == translation.id }
        if selectedTranslations.isEmpty {
            selectedTranslations = [Translation.defaultTranslation]
            primaryTranslation = Translation.defaultTranslation
        }
        saveUserPreferences()
        if let currentSurah = currentSurah {
            loadAyahs(for: currentSurah)
        }
    }
    
    func setPrimaryTranslation(_ translation: Translation) {
        primaryTranslation = translation
        if !selectedTranslations.contains(where: { $0.id == translation.id }) {
            selectedTranslations.insert(translation, at: 0)
        }
        saveUserPreferences()
    }
    
    private func loadUserPreferences() {
        if let data = UserDefaults.standard.data(forKey: "quranSelectedTranslations"),
           let translations = try? JSONDecoder().decode([Translation].self, from: data),
           !translations.isEmpty {
            selectedTranslations = Array(translations.prefix(Translation.maxTranslationsLimit))
        }
        
        if let data = UserDefaults.standard.data(forKey: "quranPrimaryTranslation"),
           let translation = try? JSONDecoder().decode(Translation.self, from: data) {
            primaryTranslation = translation
        }
    }
    
    private func saveUserPreferences() {
        if let data = try? JSONEncoder().encode(selectedTranslations) {
            UserDefaults.standard.set(data, forKey: "quranSelectedTranslations")
        }
        
        if let data = try? JSONEncoder().encode(primaryTranslation) {
            UserDefaults.standard.set(data, forKey: "quranPrimaryTranslation")
        }
    }
    

    
    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.allowBluetoothA2DP, .mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to setup audio session: \(error)")
        }
    }
    

    
    func loadSurahs() {
        isLoading = true
        
        guard let url = URL(string: "https://api.quran.com/api/v4/chapters") else {
            loadDefaultSurahs()
            return
        }
        
        URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let data = data,
                   let response = try? JSONDecoder().decode(QuranComChaptersResponse.self, from: data) {
                    self.surahs = response.chapters.map { chapter in
                        Surah(
                            number: chapter.id,
                            englishName: chapter.nameSimple,
                            arabicName: chapter.nameArabic,
                            totalAyahs: chapter.versesCount,
                            revelationType: chapter.revelationPlace
                        )
                    }
                } else {
                    self.loadDefaultSurahs()
                }
                self.isLoading = false
            }
        }.resume()
    }
    
    private func loadDefaultSurahs() {
        surahs = [
            Surah(number: 1, englishName: "Al-Fatihah", arabicName: "الفاتحة", totalAyahs: 7, revelationType: "Meccan"),
            Surah(number: 2, englishName: "Al-Baqarah", arabicName: "البقرة", totalAyahs: 286, revelationType: "Medinan"),
            Surah(number: 3, englishName: "Ali 'Imran", arabicName: "آل عمران", totalAyahs: 200, revelationType: "Medinan"),
            Surah(number: 4, englishName: "An-Nisa", arabicName: "النساء", totalAyahs: 176, revelationType: "Medinan"),
            Surah(number: 5, englishName: "Al-Ma'idah", arabicName: "المائدة", totalAyahs: 120, revelationType: "Medinan")
        ]
    }
    
    func loadReciters() {
        // Top 5 professional reciters as specified
        reciters = [
            Reciter(id: 2, name: "Abdul Basit Abdul Samad", arabicName: "عبد الباسط عبد الصمد", audioURL: "2"),
            Reciter(id: 7, name: "Mishary Rashid Alafasy", arabicName: "مشاري راشد العفاسي", audioURL: "7"),
            Reciter(id: 5, name: "Saad Al Ghamdi", arabicName: "سعد الغامدي", audioURL: "5"),
            Reciter(id: 6, name: "Maher Al Mueaqly", arabicName: "ماهر المعيقلي", audioURL: "6"),
            Reciter(id: 3, name: "Abdur-Rahman as-Sudais", arabicName: "عبد الرحمن السديس", audioURL: "3")
        ]
    }
    
    func loadJuzzes() {
        juzzes = [
            Juzz(number: 1, name: "Alif Lam Meem", startSurah: 1, startAyah: 1, endSurah: 2, endAyah: 141),
            Juzz(number: 2, name: "Sayaqool", startSurah: 2, startAyah: 142, endSurah: 2, endAyah: 252),
            Juzz(number: 3, name: "Tilkal Rusul", startSurah: 2, startAyah: 253, endSurah: 3, endAyah: 92),
            Juzz(number: 4, name: "Lan Tana Loo", startSurah: 3, startAyah: 93, endSurah: 4, endAyah: 23),
            Juzz(number: 5, name: "Wal Mohsanat", startSurah: 4, startAyah: 24, endSurah: 4, endAyah: 147),
            Juzz(number: 6, name: "La Yuhibbullah", startSurah: 4, startAyah: 148, endSurah: 5, endAyah: 81),
            Juzz(number: 7, name: "Wa Iza Samiu", startSurah: 5, startAyah: 82, endSurah: 6, endAyah: 110),
            Juzz(number: 8, name: "Wa Lau Annana", startSurah: 6, startAyah: 111, endSurah: 7, endAyah: 87),
            Juzz(number: 9, name: "Qalal Malao", startSurah: 7, startAyah: 88, endSurah: 8, endAyah: 40),
            Juzz(number: 10, name: "Wa A'lamu", startSurah: 8, startAyah: 41, endSurah: 9, endAyah: 92),
            Juzz(number: 11, name: "Yatazeroon", startSurah: 9, startAyah: 93, endSurah: 11, endAyah: 5),
            Juzz(number: 12, name: "Wa Mamin Da'abat", startSurah: 11, startAyah: 6, endSurah: 12, endAyah: 52),
            Juzz(number: 13, name: "Wa Ma Ubrioo", startSurah: 12, startAyah: 53, endSurah: 14, endAyah: 52),
            Juzz(number: 14, name: "Rubama", startSurah: 15, startAyah: 1, endSurah: 16, endAyah: 128),
            Juzz(number: 15, name: "Subhan Allazi", startSurah: 17, startAyah: 1, endSurah: 18, endAyah: 74),
            Juzz(number: 16, name: "Qal Alam", startSurah: 18, startAyah: 75, endSurah: 20, endAyah: 135),
            Juzz(number: 17, name: "Iqtaraba", startSurah: 21, startAyah: 1, endSurah: 22, endAyah: 78),
            Juzz(number: 18, name: "Qad Aflaha", startSurah: 23, startAyah: 1, endSurah: 25, endAyah: 20),
            Juzz(number: 19, name: "Wa Qalallazina", startSurah: 25, startAyah: 21, endSurah: 27, endAyah: 55),
            Juzz(number: 20, name: "A'man Khalaq", startSurah: 27, startAyah: 56, endSurah: 29, endAyah: 45),
            Juzz(number: 21, name: "Utlu Ma Oohi", startSurah: 29, startAyah: 46, endSurah: 33, endAyah: 30),
            Juzz(number: 22, name: "Wa Man Yaqnut", startSurah: 33, startAyah: 31, endSurah: 36, endAyah: 27),
            Juzz(number: 23, name: "Wa Maliya", startSurah: 36, startAyah: 28, endSurah: 39, endAyah: 31),
            Juzz(number: 24, name: "Faman Azlam", startSurah: 39, startAyah: 32, endSurah: 41, endAyah: 46),
            Juzz(number: 25, name: "Elahe Yuraddo", startSurah: 41, startAyah: 47, endSurah: 45, endAyah: 37),
            Juzz(number: 26, name: "Ha'a Meem", startSurah: 46, startAyah: 1, endSurah: 51, endAyah: 30),
            Juzz(number: 27, name: "Qala Fama Khatbukum", startSurah: 51, startAyah: 31, endSurah: 57, endAyah: 29),
            Juzz(number: 28, name: "Qad Sami Allah", startSurah: 58, startAyah: 1, endSurah: 66, endAyah: 12),
            Juzz(number: 29, name: "Tabarakallazi", startSurah: 67, startAyah: 1, endSurah: 77, endAyah: 50),
            Juzz(number: 30, name: "Amma Yatasa'aloon", startSurah: 78, startAyah: 1, endSurah: 114, endAyah: 6)
        ]
    }
    
    func loadAyahs(for surah: Surah) {
        isLoading = true
        errorMessage = nil
        currentSurah = surah
        
        // Build translation IDs string for API call
        let translationIds = selectedTranslations.map { String($0.id) }.joined(separator: ",")
        
        // Primary: Quran.com API with multiple translations
        guard let url = URL(string: "https://api.quran.com/api/v4/verses/by_chapter/\(surah.number)?words=false&translations=\(translationIds)&fields=text_uthmani&per_page=300") else {
            DispatchQueue.main.async {
                self.loadDefaultAyahs(for: surah)
                self.isLoading = false
            }
            return
        }
        
        let task = URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let data = data,
                   let response = try? JSONDecoder().decode(QuranComVersesResponse.self, from: data) {
                    self.ayahs = response.verses.map { verse in
                        var translationsDict: [Int: String] = [:]
                        
                        // Map translations using resource_id to ensure correct matching
                        if let translations = verse.translations {
                            for translation in translations {
                                if let resourceId = translation.resourceId {
                                    let cleanText = translation.text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression, range: nil)
                                    translationsDict[resourceId] = cleanText
                                } else {
                                    // Fallback: use index-based mapping if resource_id is not available
                                    if let index = translations.firstIndex(where: { $0.text == translation.text }),
                                       index < self.selectedTranslations.count {
                                        let translationId = self.selectedTranslations[index].id
                                        let cleanText = translation.text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression, range: nil)
                                        translationsDict[translationId] = cleanText
                                    }
                                }
                            }
                        }
                        
                        return Ayah(
                            number: verse.verseNumber,
                            arabicText: verse.textUthmani,
                            translations: translationsDict
                        )
                    }
                    self.errorMessage = nil
                } else {
                    self.loadDefaultAyahs(for: surah)
                }
                self.isLoading = false
            }
        }
        task.resume()
    }
    

    

    
    private func loadDefaultAyahs(for surah: Surah) {
        errorMessage = "Unable to load Quran text. Please check your internet connection."
        
        if surah.number == 1 {
            let defaultTranslations = [20: ""]
            ayahs = [
                Ayah(number: 1, arabicText: "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ", translations: [20: "In the name of Allah, the Entirely Merciful, the Especially Merciful."]),
                Ayah(number: 2, arabicText: "الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ", translations: [20: "[All] praise is [due] to Allah, Lord of the worlds -"]),
                Ayah(number: 3, arabicText: "الرَّحْمَٰنِ الرَّحِيمِ", translations: [20: "The Entirely Merciful, the Especially Merciful,"]),
                Ayah(number: 4, arabicText: "مَالِكِ يَوْمِ الدِّينِ", translations: [20: "Sovereign of the Day of Recompense."]),
                Ayah(number: 5, arabicText: "إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ", translations: [20: "It is You we worship and You we ask for help."]),
                Ayah(number: 6, arabicText: "اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ", translations: [20: "Guide us to the straight path -"]),
                Ayah(number: 7, arabicText: "صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ", translations: [20: "The path of those upon whom You have bestowed favor, not of those who have evoked [Your] anger or of those who are astray."])
            ]
            errorMessage = nil
        }
    }
    
    func playAyah(surah: Surah, ayah: Int, reciter: Reciter) {
        currentReciter = reciter
        currentSurah = surah
        currentAyahIndex = ayah - 1
        playActualAyah(surah: surah, ayah: ayah, reciter: reciter)
        preloadNextAyah(surah: surah, ayah: ayah, reciter: reciter)
    }
    
    private func playActualAyah(surah: Surah, ayah: Int, reciter: Reciter) {
        if let cachedData = audioPreloader.getCachedAudio(for: surah.number, ayah: ayah, reciter: reciter) {
            playAudioFromData(cachedData)
        } else {
            let audioURL = getAudioURL(surah: surah.number, ayah: ayah, reciter: reciter)
            playAudioFromURL(audioURL)
        }
        
        // Preload next few ayahs
        audioPreloader.preloadRange(surah: surah.number, startAyah: ayah + 1, endAyah: ayah + 3, reciter: reciter)
    }
    
    private func playAudioFromURL(_ url: URL, completion: ((Bool) -> Void)? = nil) {
        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            guard let data = data, error == nil else {
                // Try fallback URL
                let fallbackURL = self?.getFallbackAudioURL(from: url)
                if let fallbackURL = fallbackURL {
                    self?.playAudioFromURL(fallbackURL, completion: completion)
                } else {
                    completion?(false)
                }
                return
            }
            
            DispatchQueue.main.async {
                self?.playAudioFromData(data)
                completion?(true)
            }
        }.resume()
    }
    
    private func playAudioFromData(_ data: Data) {
        do {
            audioPlayer = try AVAudioPlayer(data: data)
            audioPlayer?.delegate = self
            audioPlayer?.rate = playbackSpeed
            audioPlayer?.play()
            isPlaying = true
        } catch {
            print("Failed to play audio: \(error)")
        }
    }
    
    private func preloadNextAyah(surah: Surah, ayah: Int, reciter: Reciter) {
        guard ayah < surah.totalAyahs else { return }
        
        let nextAyah = ayah + 1
        audioPreloader.preloadAudio(for: surah.number, ayah: nextAyah, reciter: reciter) { _ in }
    }
    
    func setPlaybackSpeed(_ speed: Float) {
        playbackSpeed = speed
        audioPlayer?.rate = speed
    }
    
    func setAutoPlay(_ enabled: Bool) {
        autoPlayEnabled = enabled
    }
    
    func stopAudio() {
        audioPlayer?.stop()
        isPlaying = false
    }
    
    private func getAudioURL(surah: Int, ayah: Int, reciter: Reciter) -> URL {
        // Primary: EveryAyah.com with proper file naming
        let paddedSurah = String(format: "%03d", surah)
        let paddedAyah = String(format: "%03d", ayah)
        let reciterFolder = getReciterFolder(for: reciter)
        return URL(string: "https://everyayah.com/data/\(reciterFolder)/\(paddedSurah)\(paddedAyah).mp3")!
    }
    

    
    private func getReciterFolder(for reciter: Reciter) -> String {
        switch reciter.id {
        case 7: return "MisharyRashidAlafasy/128kbps"
        case 2: return "Abdul_Basit_Murattal_192kbps"
        case 3: return "Abdurrahmaan_As-Sudais_192kbps"
        case 6: return "Maher_AlMuaiqly_128kbps"
        case 5: return "Saad_Al-Ghamdi_64kbps"
        case 9: return "Abu_Bakr_Ash-Shaatree_128kbps"
        case 1: return "Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net"
        default: return "MisharyRashidAlafasy/128kbps"
        }
    }
    
    private func getFallbackAudioURL(from originalURL: URL) -> URL? {
        // Fallback to server8.mp3quran.net
        let components = originalURL.pathComponents
        if components.count >= 2 {
            let fileName = components.last ?? "001001.mp3"
            return URL(string: "https://server8.mp3quran.net/afs/\(fileName)")
        }
        return nil
    }
}

extension QuranViewModel: AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            self.isPlaying = false
            
            // Auto-play next ayah if enabled and available
            if self.autoPlayEnabled,
               let surah = self.currentSurah,
               let reciter = self.currentReciter {
                
                if self.currentAyahIndex < self.ayahs.count - 1 {
                    // Continue to next ayah in current surah
                    self.currentAyahIndex += 1
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        self.playAyah(surah: surah, ayah: self.currentAyahIndex + 1, reciter: reciter)
                    }
                } else {
                    // Move to next surah
                    if let currentIndex = self.surahs.firstIndex(where: { $0.number == surah.number }),
                       currentIndex < self.surahs.count - 1 {
                        let nextSurah = self.surahs[currentIndex + 1]
                        self.currentSurah = nextSurah
                        self.loadAyahs(for: nextSurah)
                        self.currentAyahIndex = 0
                        
                        // Notify UI to update selected surah
                        NotificationCenter.default.post(name: NSNotification.Name("UpdateSelectedSurah"), object: nextSurah)
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            self.playAyah(surah: nextSurah, ayah: 1, reciter: reciter)
                        }
                    }
                }
            }
        }
    }
    
    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        DispatchQueue.main.async {
            self.isPlaying = false
            print("Audio decode error: \(error?.localizedDescription ?? "Unknown error")")
        }
    }
}

// MARK: - Models
struct Surah: Identifiable, Codable {
    var id = UUID()
    let number: Int
    let englishName: String
    let arabicName: String
    let totalAyahs: Int
    let revelationType: String
}

struct Ayah: Identifiable, Codable {
    var id = UUID()
    let number: Int
    let arabicText: String
    let translations: [Int: String] // Translation ID -> Text
    
    // Computed property for backward compatibility
    var translation: String {
        translations.values.first ?? ""
    }
    
    init(number: Int, arabicText: String, translation: String) {
        self.number = number
        self.arabicText = arabicText
        self.translations = [20: translation] // Default to Sahih International
    }
    
    init(number: Int, arabicText: String, translations: [Int: String]) {
        self.number = number
        self.arabicText = arabicText
        self.translations = translations
    }
    
    func getTranslation(for translationId: Int) -> String {
        return translations[translationId] ?? ""
    }
}

struct Juzz: Identifiable, Codable {
    var id = UUID()
    let number: Int
    let name: String
    let startSurah: Int
    let startAyah: Int
    let endSurah: Int
    let endAyah: Int
}

// MARK: - API Models
struct QuranAPIResponse: Codable {
    let data: [SurahData]
}

struct SurahData: Codable {
    let ayahs: [APIAyah]
}

struct APIAyah: Codable {
    let number: Int
    let numberInSurah: Int
    let text: String
}

// Quran.com API Models
struct QuranComChaptersResponse: Codable {
    let chapters: [QuranComChapter]
}

struct QuranComChapter: Codable {
    let id: Int
    let nameSimple: String
    let nameArabic: String
    let versesCount: Int
    let revelationPlace: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case nameSimple = "name_simple"
        case nameArabic = "name_arabic"
        case versesCount = "verses_count"
        case revelationPlace = "revelation_place"
    }
}

struct QuranComVersesResponse: Codable {
    let verses: [QuranComVerse]
}

struct QuranComVerse: Codable {
    let verseNumber: Int
    let textUthmani: String
    let translations: [QuranComTranslation]?
    
    enum CodingKeys: String, CodingKey {
        case verseNumber = "verse_number"
        case textUthmani = "text_uthmani"
        case translations
    }
}

struct QuranComTranslation: Codable {
    let text: String
    let resourceId: Int?
    
    enum CodingKeys: String, CodingKey {
        case text
        case resourceId = "resource_id"
    }
}

// Al-Quran Cloud Fallback Models
struct QuranMetaResponse: Codable {
    let data: QuranMeta
}

struct QuranMeta: Codable {
    let surahs: SurahReferences
}

struct SurahReferences: Codable {
    let references: [SurahReference]
}

struct SurahReference: Codable {
    let number: Int
    let name: String
    let englishName: String
    let numberOfAyahs: Int
    let revelationType: String
}

enum QuranError: Error {
    case invalidURL
    case noData
    case decodingError
}
