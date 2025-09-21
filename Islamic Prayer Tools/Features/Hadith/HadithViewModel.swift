import Foundation
import Combine

class HadithViewModel: ObservableObject {
    @Published var collections: [HadithCollection] = []
    @Published var currentHadith: Hadith?
    @Published var searchResults: [Hadith] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var canGoNext = false
    @Published var canGoPrevious = false
    
    private var currentCollection: HadithCollection?
    private var currentIndex = 0
    private var collectionHadiths: [Hadith] = []
    private var cancellables = Set<AnyCancellable>()
    private let hadithAPI = HadithAPIService.shared
    
    func loadCollections() {
        isLoading = true
        
        hadithAPI.fetchCollections()
            .sink(
                receiveCompletion: { [weak self] completion in
                    DispatchQueue.main.async {
                        self?.isLoading = false
                        if case .failure(let error) = completion {
                            self?.errorMessage = "Failed to load collections: \(error.localizedDescription)"
                        }
                    }
                },
                receiveValue: { [weak self] collections in
                    DispatchQueue.main.async {
                        self?.collections = collections
                    }
                }
            )
            .store(in: &cancellables)
    }
    

    
    func selectCollection(_ collection: HadithCollection) {
        currentCollection = collection
        let randomNumber = Int.random(in: 1...collection.totalHadiths)
        currentIndex = randomNumber - 1
        loadHadithFromCollection(collection, hadithNumber: randomNumber)
    }
    
    private func loadHadithFromCollection(_ collection: HadithCollection, hadithNumber: Int) {
        isLoading = true
        errorMessage = nil
        
        hadithAPI.fetchHadith(collection: collection.id, hadithNumber: hadithNumber)
            .sink(
                receiveCompletion: { [weak self] completion in
                    DispatchQueue.main.async {
                        self?.isLoading = false
                        if case .failure(let error) = completion {
                            self?.errorMessage = "Failed to load hadith from API: \(error.localizedDescription)"
                            print("Hadith API Error: \(error)")
                        }
                    }
                },
                receiveValue: { [weak self] hadith in
                    DispatchQueue.main.async {
                        self?.currentHadith = hadith
                        self?.updateNavigationState()
                    }
                }
            )
            .store(in: &cancellables)
    }
    

    
    private func loadSampleHadith(for collection: HadithCollection) {
        let sampleHadiths = getSampleHadiths(for: collection.id)
        if !sampleHadiths.isEmpty {
            let randomIndex = Int.random(in: 0..<sampleHadiths.count)
            currentHadith = sampleHadiths[randomIndex]
            collectionHadiths = sampleHadiths
            currentIndex = randomIndex
            updateNavigationState()
        }
    }
    
    func searchHadiths(query: String, collection: String? = nil) {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else {
            searchResults = []
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        let searchCollection = collection
        
        // First try local search for immediate results
        let localResults = searchInSampleData(query: trimmedQuery, collection: searchCollection)
        searchResults = localResults
        
        // Then try API search
        hadithAPI.searchHadiths(query: trimmedQuery, collection: searchCollection)
            .sink(
                receiveCompletion: { [weak self] completion in
                    DispatchQueue.main.async {
                        self?.isLoading = false
                        if case .failure(let error) = completion {
                            print("API search failed: \(error), using local results")
                            // Keep local results if API fails
                            if self?.searchResults.isEmpty == true {
                                self?.errorMessage = "No results found for '\(trimmedQuery)'"
                            }
                        }
                    }
                },
                receiveValue: { [weak self] hadiths in
                    DispatchQueue.main.async {
                        if !hadiths.isEmpty {
                            // Use API results if available
                            self?.searchResults = hadiths
                        }
                        // If API returns empty but we have local results, keep local results
                        if self?.searchResults.isEmpty == true {
                            self?.errorMessage = "No results found for '\(trimmedQuery)'"
                        }
                    }
                }
            )
            .store(in: &cancellables)
    }
    

    
    private func searchInSampleData(query: String, collection: String? = nil) -> [Hadith] {
        let collectionsToSearch = collection != nil ? [collection!] : collections.map { $0.id }
        let allSampleHadiths = collectionsToSearch.flatMap { getSampleHadiths(for: $0) }
        
        let lowercaseQuery = query.lowercased()
        let queryWords = lowercaseQuery.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        
        return allSampleHadiths.filter { hadith in
            // Check if any query word matches any field
            queryWords.contains { word in
                hadith.translation.localizedCaseInsensitiveContains(word) ||
                hadith.narrator.localizedCaseInsensitiveContains(word) ||
                hadith.collection.localizedCaseInsensitiveContains(word) ||
                hadith.book.localizedCaseInsensitiveContains(word) ||
                hadith.chapter.localizedCaseInsensitiveContains(word) ||
                hadith.arabicText.localizedCaseInsensitiveContains(word) ||
                hadith.reference.localizedCaseInsensitiveContains(word) ||
                // Search for common Islamic terms
                (word.contains("prayer") && (hadith.translation.localizedCaseInsensitiveContains("salah") || hadith.translation.localizedCaseInsensitiveContains("prayer"))) ||
                (word.contains("faith") && (hadith.translation.localizedCaseInsensitiveContains("iman") || hadith.translation.localizedCaseInsensitiveContains("faith"))) ||
                (word.contains("charity") && (hadith.translation.localizedCaseInsensitiveContains("zakat") || hadith.translation.localizedCaseInsensitiveContains("charity")))
            }
        }
    }
    
    func clearSearch() {
        searchResults = []
    }
    
    func selectHadith(_ hadith: Hadith) {
        currentHadith = hadith
        updateNavigationState()
    }
    
    func nextHadith() {
        guard canGoNext else { return }
        
        if !collectionHadiths.isEmpty {
            currentIndex = min(currentIndex + 1, collectionHadiths.count - 1)
            currentHadith = collectionHadiths[currentIndex]
        } else if let collection = currentCollection {
            loadHadithFromCollection(collection, hadithNumber: currentIndex + 2)
            currentIndex += 1
        }
        
        updateNavigationState()
    }
    
    func previousHadith() {
        guard canGoPrevious else { return }
        
        if !collectionHadiths.isEmpty {
            currentIndex = max(currentIndex - 1, 0)
            currentHadith = collectionHadiths[currentIndex]
        } else if let collection = currentCollection, currentIndex > 0 {
            loadHadithFromCollection(collection, hadithNumber: currentIndex)
            currentIndex -= 1
        }
        
        updateNavigationState()
    }
    
    func getRandomHadith() {
        guard let collection = currentCollection else { return }
        let randomNumber = Int.random(in: 1...collection.totalHadiths)
        loadHadithFromCollection(collection, hadithNumber: randomNumber)
    }
    
    func loadRandomHadith(from collection: HadithCollection) {
        let randomNumber = Int.random(in: 1...collection.totalHadiths)
        loadHadithFromCollection(collection, hadithNumber: randomNumber)
    }
    
    func fetchDailyHadith(collection: String, hadithNumber: Int, completion: @escaping (Hadith?) -> Void) {
        hadithAPI.fetchHadith(collection: collection, hadithNumber: hadithNumber)
            .sink(
                receiveCompletion: { result in
                    if case .failure(let error) = result {
                        print("Daily Hadith API Error: \(error)")
                        // Fallback to sample hadith if API fails
                        let sampleHadiths = self.getSampleHadiths(for: collection)
                        if !sampleHadiths.isEmpty {
                            let fallbackIndex = (hadithNumber - 1) % sampleHadiths.count
                            completion(sampleHadiths[fallbackIndex])
                        } else {
                            completion(nil)
                        }
                    }
                },
                receiveValue: { hadith in
                    completion(hadith)
                }
            )
            .store(in: &cancellables)
    }
    
    func getRandomDailyHadith(completion: @escaping (Hadith?) -> Void) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let daysSince1970 = Int(today.timeIntervalSince1970 / 86400)
        
        // Use day as seed for consistent daily randomness
        var generator = SeededRandomGenerator(seed: UInt64(daysSince1970))
        
        let collections = [("bukhari", 7563), ("muslim", 7190), ("tirmidhi", 3956), ("abudawud", 5274)]
        let randomCollectionIndex = Int(generator.next() % UInt64(collections.count))
        let (selectedCollection, maxHadiths) = collections[randomCollectionIndex]
        
        let randomHadithNumber = Int(generator.next() % UInt64(maxHadiths)) + 1
        
        fetchDailyHadith(collection: selectedCollection, hadithNumber: randomHadithNumber, completion: completion)
    }
    
    func getJumaHadith(completion: @escaping (Hadith?) -> Void) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let weeksSince1970 = Int(today.timeIntervalSince1970 / (86400 * 7))
        
        // Use week as seed for consistent weekly randomness
        var generator = SeededRandomGenerator(seed: UInt64(weeksSince1970))
        
        // Try API search for Friday/Juma'a hadiths first
        let jumaQueries = ["friday", "juma", "jumua", "congregation", "weekly prayer"]
        let randomQuery = jumaQueries[Int(generator.next()) % jumaQueries.count]
        hadithAPI.searchHadiths(query: randomQuery, collection: nil)
            .sink(
                receiveCompletion: { [weak self] result in
                    if case .failure = result {
                        // Fallback to hardcoded hadiths
                        let jumaHadiths = self?.getJumaHadiths() ?? []
                        if !jumaHadiths.isEmpty {
                            let randomIndex = Int(generator.next() % UInt64(jumaHadiths.count))
                            completion(jumaHadiths[randomIndex])
                        } else {
                            completion(nil)
                        }
                    }
                },
                receiveValue: { hadiths in
                    if !hadiths.isEmpty {
                        let randomIndex = Int(generator.next() % UInt64(hadiths.count))
                        completion(hadiths[randomIndex])
                    } else {
                        // Fallback to hardcoded hadiths
                        let jumaHadiths = self.getJumaHadiths()
                        let randomIndex = Int(generator.next() % UInt64(jumaHadiths.count))
                        completion(jumaHadiths[randomIndex])
                    }
                }
            )
            .store(in: &cancellables)
    }
    
    private func updateNavigationState() {
        if !collectionHadiths.isEmpty {
            canGoPrevious = currentIndex > 0
            canGoNext = currentIndex < collectionHadiths.count - 1
        } else {
            canGoPrevious = currentIndex > 0
            canGoNext = true // Assume there are more hadiths available
        }
    }
    
    private func getSampleHadiths(for collectionId: String) -> [Hadith] {
        switch collectionId {
        case "bukhari":
            return [
                Hadith(
                    id: "bukhari-1",
                    collection: "Sahih Bukhari",
                    book: "Book of Revelation",
                    chapter: "How the Divine Inspiration was revealed",
                    hadithNumber: "1",
                    arabicText: "إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى فَمَنْ كَانَتْ هِجْرَتُهُ إِلَى اللَّهِ وَرَسُولِهِ فَهِجْرَتُهُ إِلَى اللَّهِ وَرَسُولِهِ وَمَنْ كَانَتْ هِجْرَتُهُ لِدُنْيَا يُصِيبُهَا أَوِ امْرَأَةٍ يَنْكِحُهَا فَهِجْرَتُهُ إِلَى مَا هَاجَرَ إِلَيْهِ",
                    translation: "Actions are but by intention and every man shall have only that which he intended. Thus he whose migration was for Allah and His messenger, his migration was for Allah and His messenger, and he whose migration was to achieve some worldly benefit or to take some woman in marriage, his migration was for that for which he migrated.",
                    narrator: "Umar ibn al-Khattab",
                    grade: "Sahih (Authentic)",
                    reference: "Bukhari 1:1",
                    featured: true
                ),
                Hadith(
                    id: "bukhari-8",
                    collection: "Sahih Bukhari",
                    book: "Book of Faith",
                    chapter: "The Statement of the Prophet",
                    hadithNumber: "8",
                    arabicText: "أُمِرْتُ أَنْ أُقَاتِلَ النَّاسَ حَتَّى يَشْهَدُوا أَنْ لاَ إِلَهَ إِلاَّ اللَّهُ وَأَنَّ مُحَمَّدًا رَسُولُ اللَّهِ",
                    translation: "I have been ordered to fight the people till they say: None has the right to be worshipped but Allah, and whoever said it then he will save his life and property from me except on breaking the law of Islam, and his accounts will be with Allah.",
                    narrator: "Ibn Umar",
                    grade: "Sahih (Authentic)",
                    reference: "Bukhari 1:8",
                    featured: true
                ),
                Hadith(
                    id: "bukhari-50",
                    collection: "Sahih Bukhari",
                    book: "Book of Prayer",
                    chapter: "The times of prayer",
                    hadithNumber: "50",
                    arabicText: "الصَّلاَةُ خَيْرٌ مِنَ النَّوْمِ",
                    translation: "Prayer is better than sleep. The Prophet used to pray at night until his feet became swollen.",
                    narrator: "Aisha",
                    grade: "Sahih (Authentic)",
                    reference: "Bukhari 1:50"
                ),
                Hadith(
                    id: "bukhari-73",
                    collection: "Sahih Bukhari",
                    book: "Book of Knowledge",
                    chapter: "The virtue of knowledge",
                    hadithNumber: "73",
                    arabicText: "طَلَبُ الْعِلْمِ فَرِيضَةٌ عَلَى كُلِّ مُسْلِمٍ",
                    translation: "Seeking knowledge is an obligation upon every Muslim. Whoever seeks a path to knowledge, Allah will make easy for him a path to Paradise.",
                    narrator: "Anas ibn Malik",
                    grade: "Sahih (Authentic)",
                    reference: "Bukhari 1:73"
                )
            ]
        case "muslim":
            return [
                Hadith(
                    id: "muslim-1",
                    collection: "Sahih Muslim",
                    book: "Book of Faith",
                    chapter: "The Pillars of Islam and Faith",
                    hadithNumber: "1",
                    arabicText: "بُنِيَ الإِسْلاَمُ عَلَى خَمْسٍ شَهَادَةِ أَنْ لاَ إِلَهَ إِلاَّ اللَّهُ وَأَنَّ مُحَمَّدًا رَسُولُ اللَّهِ وَإِقَامِ الصَّلاَةِ وَإِيتَاءِ الزَّكَاةِ وَالْحَجِّ وَصَوْمِ رَمَضَانَ",
                    translation: "Islam is built upon five pillars: testifying that there is no god but Allah and that Muhammad is His messenger, performing the prayer, paying the zakat, making the pilgrimage to the House, and fasting in Ramadan.",
                    narrator: "Ibn Umar",
                    grade: "Sahih (Authentic)",
                    reference: "Muslim 16",
                    featured: true
                ),
                Hadith(
                    id: "muslim-2",
                    collection: "Sahih Muslim",
                    book: "Book of Prayer",
                    chapter: "The Excellence of Prayer",
                    hadithNumber: "223",
                    arabicText: "الصَّلاَةُ عِمَادُ الدِّينِ",
                    translation: "Prayer is the pillar of religion. Whoever establishes it has established religion, and whoever abandons it has demolished religion.",
                    narrator: "Umar ibn al-Khattab",
                    grade: "Sahih (Authentic)",
                    reference: "Muslim 223"
                ),
                Hadith(
                    id: "muslim-55",
                    collection: "Sahih Muslim",
                    book: "Book of Charity",
                    chapter: "The virtue of charity",
                    hadithNumber: "55",
                    arabicText: "الصَّدَقَةُ تُطْفِئُ الْخَطِيئَةَ كَمَا يُطْفِئُ الْمَاءُ النَّارَ",
                    translation: "Charity extinguishes sin as water extinguishes fire. Give charity without delay, for it stands in the way of calamity.",
                    narrator: "Ka'b ibn Ujrah",
                    grade: "Sahih (Authentic)",
                    reference: "Muslim 55"
                ),
                Hadith(
                    id: "muslim-99",
                    collection: "Sahih Muslim",
                    book: "Book of Faith",
                    chapter: "The description of Paradise",
                    hadithNumber: "99",
                    arabicText: "مَنْ آمَنَ بِاللَّهِ وَالْيَوْمِ الآخِرِ فَلْيَقُلْ خَيْرًا أَوْ لِيَصْمُتْ",
                    translation: "Whoever believes in Allah and the Last Day should speak good or remain silent. And whoever believes in Allah and the Last Day should be generous to his neighbor.",
                    narrator: "Abu Hurairah",
                    grade: "Sahih (Authentic)",
                    reference: "Muslim 99"
                )
            ]
        case "tirmidhi":
            return [
                Hadith(
                    id: "tirmidhi-1",
                    collection: "Jami at-Tirmidhi",
                    book: "Book of Righteousness",
                    chapter: "Kindness to parents",
                    hadithNumber: "1899",
                    arabicText: "رِضَا الرَّبِّ فِي رِضَا الْوَالِدِ وَسَخَطُ الرَّبِّ فِي سَخَطِ الْوَالِدِ",
                    translation: "The pleasure of the Lord lies in the pleasure of the parent. The anger of the Lord lies in the anger of the parent.",
                    narrator: "Abdullah ibn Amr",
                    grade: "Hasan (Good)",
                    reference: "Tirmidhi 1899"
                ),
                Hadith(
                    id: "tirmidhi-2518",
                    collection: "Jami at-Tirmidhi",
                    book: "Book of Supplications",
                    chapter: "Excellence of remembrance of Allah",
                    hadithNumber: "2518",
                    arabicText: "أَحَبُّ الْكَلاَمِ إِلَى اللَّهِ أَرْبَعٌ سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ وَلاَ إِلَهَ إِلاَّ اللَّهُ وَاللَّهُ أَكْبَرُ",
                    translation: "The most beloved words to Allah are four: Glory be to Allah, praise be to Allah, there is no god but Allah, and Allah is the Greatest.",
                    narrator: "Samura ibn Jundab",
                    grade: "Hasan (Good)",
                    reference: "Tirmidhi 2518"
                )
            ]
        case "abudawud":
            return [
                Hadith(
                    id: "abudawud-1",
                    collection: "Sunan Abu Dawud",
                    book: "Book of Prayer",
                    chapter: "Prayer times",
                    hadithNumber: "393",
                    arabicText: "وَقْتُ الْمَغْرِبِ إِذَا غَرَبَتِ الشَّمْسُ مَا لَمْ يَغِبِ الشَّفَقُ",
                    translation: "The time for the Maghrib prayer is when the sun sets until the twilight disappears.",
                    narrator: "Abdullah ibn Amr",
                    grade: "Sahih (Authentic)",
                    reference: "Abu Dawud 393"
                ),
                Hadith(
                    id: "abudawud-4682",
                    collection: "Sunan Abu Dawud",
                    book: "Book of General Behavior",
                    chapter: "Good character",
                    hadithNumber: "4682",
                    arabicText: "إِنَّ مِنْ أَحَبِّكُمْ إِلَيَّ وَأَقْرَبِكُمْ مِنِّي مَجْلِسًا يَوْمَ الْقِيَامَةِ أَحَاسِنَكُمْ أَخْلاَقًا",
                    translation: "The dearest and nearest among you to me on the Day of Resurrection will be one who is the best of you in character.",
                    narrator: "Jabir ibn Abdullah",
                    grade: "Hasan (Good)",
                    reference: "Abu Dawud 4682"
                )
            ]
        default:
            return []
        }
    }
    
    private func getJumaHadiths() -> [Hadith] {
        return [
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
                translation: "The best day on which the sun has risen is Friday. On it Adam was created, on it he was made to enter Paradise, and on it he was expelled from it.",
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
                collection: "Sunan Abu Dawud",
                book: "Book of Prayer",
                chapter: "Friday Prayer",
                hadithNumber: "1047",
                arabicText: "أَكثِروا عَلَيَّ مِنَ الصَّلاةِ يَومَ الجُمُعَةِ وَلَيلَةَ الجُمُعَةِ",
                translation: "Send abundant blessings upon me on Friday and the night of Friday, for your blessings are presented to me.",
                narrator: "Aws ibn Aws",
                grade: "Hasan (Good)",
                reference: "Abu Dawud 1047"
            ),
            Hadith(
                id: "juma-5",
                collection: "Sahih Bukhari",
                book: "Book of Friday Prayer",
                chapter: "Ghusl on Friday",
                hadithNumber: "877",
                arabicText: "مَن اغتَسَلَ يَومَ الجُمُعَةِ غُسلَ الجَنابَةِ ثُمَّ راحَ فَكَأَنَّما قَرَّبَ بَدَنَةً",
                translation: "Whoever takes a bath on Friday like the bath for ceremonial purity and then goes (to the mosque), it is as if he offered a camel as sacrifice.",
                narrator: "Abu Hurairah",
                grade: "Sahih (Authentic)",
                reference: "Bukhari 877"
            )
        ]
    }
}



// MARK: - Models
struct HadithCollection: Identifiable, Codable {
    let id: String
    let name: String
    let arabicName: String
    let description: String?
    let totalHadiths: Int
    
    init(id: String, name: String, arabicName: String, totalHadiths: Int, description: String? = nil) {
        self.id = id
        self.name = name
        self.arabicName = arabicName
        self.totalHadiths = totalHadiths
        self.description = description
    }
}




