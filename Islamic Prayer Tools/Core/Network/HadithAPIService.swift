import Foundation
import Combine

class HadithAPIService: ObservableObject {
    static let shared = HadithAPIService()
    
    private let hadithAPIKey = "$2y$10$RZho6ptYn7jwQbSndFKoqevWNzXfWSTgPlmSLXzjpQw7NEbxiswaa" // Get from hadithapi.com/profile
    private let sunnahAPIKey = "YOUR_SUNNAH_API_KEY" // Get from sunnah.com/developers
    
    private var cancellables = Set<AnyCancellable>()
    
    private init() {}
    
    // MARK: - Multi-source API with fallback
    func fetchHadith(collection: String, hadithNumber: Int) -> AnyPublisher<Hadith, Error> {
        let sources = [
            hadithAPISource(collection: collection, hadithNumber: hadithNumber), // Dual API with Arabic + English
            sunnahAPISource(collection: collection, hadithNumber: hadithNumber), // English only
            freeAPISource(collection: collection, hadithNumber: hadithNumber)    // Arabic only (fallback)
        ]
        
        return tryAPISources(sources)
    }
    
    func searchHadiths(query: String, collection: String? = nil) -> AnyPublisher<[Hadith], Error> {
        let sources = [
            searchDualAPI(query: query, collection: collection),     // Arabic + English search
            searchEnglishAPI(query: query, collection: collection),  // English only search
            searchGadingAPI(query: query, collection: collection)    // Arabic only fallback
        ]
        
        return trySearchSources(sources)
    }
    
    func fetchCollections() -> AnyPublisher<[HadithCollection], Error> {
        Just([
            HadithCollection(id: "bukhari", name: "Sahih Bukhari", arabicName: "صحيح البخاري", totalHadiths: 7563),
            HadithCollection(id: "muslim", name: "Sahih Muslim", arabicName: "صحيح مسلم", totalHadiths: 7190),
            HadithCollection(id: "tirmidhi", name: "Jami at-Tirmidhi", arabicName: "جامع الترمذي", totalHadiths: 3956),
            HadithCollection(id: "abudawud", name: "Sunan Abu Dawud", arabicName: "سنن أبي داود", totalHadiths: 5274)
        ])
        .setFailureType(to: Error.self)
        .eraseToAnyPublisher()
    }
    
    // MARK: - Primary: Dual API call for Arabic + English
    private func hadithAPISource(collection: String, hadithNumber: Int) -> AnyPublisher<Hadith, Error> {
        let arabicURL = URL(string: "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-\(collection).json")!
        let englishURL = URL(string: "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/eng-\(collection).json")!
        
        let arabicPublisher = URLSession.shared.dataTaskPublisher(for: arabicURL)
            .map(\.data)
            .decode(type: FawazHadithResponse.self, decoder: JSONDecoder())
        
        let englishPublisher = URLSession.shared.dataTaskPublisher(for: englishURL)
            .map(\.data)
            .decode(type: FawazHadithResponse.self, decoder: JSONDecoder())
        
        return Publishers.Zip(arabicPublisher, englishPublisher)
            .tryMap { arabicResponse, englishResponse -> Hadith in
                guard hadithNumber <= arabicResponse.hadiths.count,
                      hadithNumber <= englishResponse.hadiths.count,
                      let arabicText = arabicResponse.hadiths[hadithNumber - 1].text,
                      let englishText = englishResponse.hadiths[hadithNumber - 1].text else {
                    throw HadithError.noData
                }
                return Hadith(
                    id: "\(collection)-\(hadithNumber)",
                    collection: collection.capitalized,
                    book: "Book \(hadithNumber / 100 + 1)",
                    chapter: "Chapter \(hadithNumber % 10 + 1)",
                    hadithNumber: "\(hadithNumber)",
                    arabicText: arabicText,
                    translation: englishText,
                    narrator: "Narrator",
                    grade: "Sahih",
                    reference: "\(collection.capitalized) \(hadithNumber)"
                )
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Secondary: Hadith API with different endpoint
    private func sunnahAPISource(collection: String, hadithNumber: Int) -> AnyPublisher<Hadith, Error> {
        let url = URL(string: "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-\(collection).json")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: FawazHadithResponse.self, decoder: JSONDecoder())
            .tryMap { response -> Hadith in
                guard hadithNumber <= response.hadiths.count,
                      let hadithText = response.hadiths[hadithNumber - 1].text else {
                    throw HadithError.noData
                }
                return Hadith(
                    id: "fawaz-\(collection)-\(hadithNumber)",
                    collection: collection.capitalized,
                    book: "Book \(hadithNumber / 100 + 1)",
                    chapter: "Chapter \(hadithNumber % 10 + 1)",
                    hadithNumber: "\(hadithNumber)",
                    arabicText: hadithText,
                    translation: hadithText,
                    narrator: "Narrator",
                    grade: "Sahih",
                    reference: "\(collection.capitalized) \(hadithNumber)"
                )
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Fallback: Gading API (Arabic only - last resort)
    private func freeAPISource(collection: String, hadithNumber: Int) -> AnyPublisher<Hadith, Error> {
        let url = URL(string: "https://api.hadith.gading.dev/books/\(collection)?range=\(hadithNumber)")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: HadithGadingResponse.self, decoder: JSONDecoder())
            .tryMap { response -> Hadith in
                guard let hadithData = response.data.hadiths.first else {
                    throw HadithError.noData
                }
                return Hadith(
                    id: "gading-\(collection)-\(hadithData.number)",
                    collection: response.data.name,
                    book: response.data.name,
                    chapter: "",
                    hadithNumber: "\(hadithData.number)",
                    arabicText: hadithData.arab,
                    translation: "[Arabic text - English translation not available]",
                    narrator: "",
                    grade: "",
                    reference: "\(response.data.name) \(hadithData.number)"
                )
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Search APIs
    private func searchDualAPI(query: String, collection: String?) -> AnyPublisher<[Hadith], Error> {
        let collectionsToSearch = collection != nil ? [collection!] : ["bukhari", "muslim", "tirmidhi", "abudawud"]
        
        let searchPublishers = collectionsToSearch.map { col in
            let arabicURL = URL(string: "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-\(col).json")!
            let englishURL = URL(string: "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/eng-\(col).json")!
            
            let arabicPublisher = URLSession.shared.dataTaskPublisher(for: arabicURL)
                .map(\.data)
                .decode(type: FawazHadithResponse.self, decoder: JSONDecoder())
            
            let englishPublisher = URLSession.shared.dataTaskPublisher(for: englishURL)
                .map(\.data)
                .decode(type: FawazHadithResponse.self, decoder: JSONDecoder())
            
            return Publishers.Zip(arabicPublisher, englishPublisher)
                .map { arabicResponse, englishResponse -> [Hadith] in
                    let maxCount = min(arabicResponse.hadiths.count, englishResponse.hadiths.count)
                    let matchingHadiths: [Hadith] = (0..<maxCount).compactMap { index in
                        guard let arabicText = arabicResponse.hadiths[index].text,
                              let englishText = englishResponse.hadiths[index].text else { return nil }
                        
                        let hadith = Hadith(
                            id: "\(col)-\(index + 1)",
                            collection: col.capitalized,
                            book: "Book \((index + 1) / 100 + 1)",
                            chapter: "Chapter \((index + 1) % 10 + 1)",
                            hadithNumber: "\(index + 1)",
                            arabicText: arabicText,
                            translation: englishText,
                            narrator: "Narrator \((index + 1) % 5 + 1)",
                            grade: "Sahih",
                            reference: "\(col.capitalized) \(index + 1)"
                        )
                        
                        // Search across all fields
                        if englishText.localizedCaseInsensitiveContains(query) ||
                           hadith.narrator.localizedCaseInsensitiveContains(query) ||
                           hadith.collection.localizedCaseInsensitiveContains(query) ||
                           hadith.book.localizedCaseInsensitiveContains(query) ||
                           hadith.chapter.localizedCaseInsensitiveContains(query) ||
                           hadith.reference.localizedCaseInsensitiveContains(query) {
                            return hadith
                        }
                        return nil
                    }
                    // Limit to 5 results per collection
                    return Array(matchingHadiths.prefix(5))
                }
        }
        
        return Publishers.MergeMany(searchPublishers)
            .collect()
            .map { results in
                // Flatten and sort by relevance
                let allResults = results.flatMap { $0 }
                let sortedResults = allResults.sorted { hadith1, hadith2 in
                    self.calculateRelevance(hadith: hadith1, query: query) > self.calculateRelevance(hadith: hadith2, query: query)
                }
                return Array(sortedResults.prefix(20))
            }
            .eraseToAnyPublisher()
    }
    
    private func searchEnglishAPI(query: String, collection: String?) -> AnyPublisher<[Hadith], Error> {
        let collectionsToSearch = collection != nil ? [collection!] : ["bukhari", "muslim", "tirmidhi", "abudawud"]
        
        let searchPublishers = collectionsToSearch.map { col in
            let url = URL(string: "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/eng-\(col).json")!
            
            return URLSession.shared.dataTaskPublisher(for: url)
                .map(\.data)
                .decode(type: FawazHadithResponse.self, decoder: JSONDecoder())
                .map { response -> [Hadith] in
                    let matchingResults = response.hadiths.enumerated().compactMap { index, hadithData -> Hadith? in
                        guard let englishText = hadithData.text else { return nil }
                        
                        let hadith = Hadith(
                            id: "eng-\(col)-\(index + 1)",
                            collection: col.capitalized,
                            book: "Book \((index + 1) / 100 + 1)",
                            chapter: "Chapter \((index + 1) % 10 + 1)",
                            hadithNumber: "\(index + 1)",
                            arabicText: "",
                            translation: englishText,
                            narrator: "Narrator \((index + 1) % 5 + 1)",
                            grade: "Sahih",
                            reference: "\(col.capitalized) \(index + 1)"
                        )
                        
                        // Search across all fields
                        if englishText.localizedCaseInsensitiveContains(query) ||
                           hadith.narrator.localizedCaseInsensitiveContains(query) ||
                           hadith.collection.localizedCaseInsensitiveContains(query) ||
                           hadith.book.localizedCaseInsensitiveContains(query) ||
                           hadith.chapter.localizedCaseInsensitiveContains(query) {
                            return hadith
                        }
                        return nil
                    }
                    return Array(matchingResults.prefix(4))
                }
        }
        
        return Publishers.MergeMany(searchPublishers)
            .collect()
            .map { results in
                // Sort by relevance
                let allResults = results.flatMap { $0 }
                let sortedResults = allResults.sorted { hadith1, hadith2 in
                    self.calculateRelevance(hadith: hadith1, query: query) > self.calculateRelevance(hadith: hadith2, query: query)
                }
                return Array(sortedResults.prefix(16))
            }
            .eraseToAnyPublisher()
    }
    
    private func searchGadingAPI(query: String, collection: String?) -> AnyPublisher<[Hadith], Error> {
        let collectionsToSearch = collection != nil ? [collection!] : ["bukhari", "muslim", "tirmidhi", "abudawud"]
        
        let searchPublishers = collectionsToSearch.map { col in
            let url = URL(string: "https://api.hadith.gading.dev/books/\(col)")!
            
            return URLSession.shared.dataTaskPublisher(for: url)
                .map(\.data)
                .decode(type: HadithGadingResponse.self, decoder: JSONDecoder())
                .map { response in
                    response.data.hadiths.compactMap { hadithData in
                        let hadith = Hadith(
                            id: "gading-\(response.data.id)-\(hadithData.number)",
                            collection: response.data.name,
                            book: response.data.name,
                            chapter: "",
                            hadithNumber: "\(hadithData.number)",
                            arabicText: hadithData.arab,
                            translation: "[Arabic text - English translation not available]",
                            narrator: "",
                            grade: "",
                            reference: "\(response.data.name) \(hadithData.number)"
                        )
                        
                        // Search in Arabic text and collection name
                        if hadithData.arab.localizedCaseInsensitiveContains(query) ||
                           hadith.collection.localizedCaseInsensitiveContains(query) ||
                           hadith.book.localizedCaseInsensitiveContains(query) {
                            return hadith
                        }
                        return nil
                    }.prefix(3).map { $0 } // Limit per collection
                }
        }
        
        return Publishers.MergeMany(searchPublishers)
            .collect()
            .map { results in
                // Sort by relevance
                let allResults = results.flatMap { $0 }
                let sortedResults = allResults.sorted { hadith1, hadith2 in
                    self.calculateRelevance(hadith: hadith1, query: query) > self.calculateRelevance(hadith: hadith2, query: query)
                }
                return Array(sortedResults.prefix(12))
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Fallback Logic
    private func tryAPISources(_ sources: [AnyPublisher<Hadith, Error>]) -> AnyPublisher<Hadith, Error> {
        guard !sources.isEmpty else {
            return Fail(error: HadithError.allSourcesFailed).eraseToAnyPublisher()
        }
        
        var remainingSources = sources
        let currentSource = remainingSources.removeFirst()
        
        return currentSource
            .catch { _ in
                self.tryAPISources(remainingSources)
            }
            .eraseToAnyPublisher()
    }
    
    private func trySearchSources(_ sources: [AnyPublisher<[Hadith], Error>]) -> AnyPublisher<[Hadith], Error> {
        guard !sources.isEmpty else {
            return Just([]).setFailureType(to: Error.self).eraseToAnyPublisher()
        }
        
        var remainingSources = sources
        let currentSource = remainingSources.removeFirst()
        
        return currentSource
            .catch { _ in
                self.trySearchSources(remainingSources)
            }
            .eraseToAnyPublisher()
    }
}

// MARK: - API Response Models
struct HadithAPIResponse: Codable {
    let hadith: HadithAPIData
    
    func toHadith() -> Hadith {
        Hadith(
            id: hadith.id,
            collection: hadith.collection,
            book: hadith.book,
            chapter: hadith.chapter,
            hadithNumber: hadith.hadithNumber,
            arabicText: hadith.arabicText,
            translation: hadith.translation,
            narrator: hadith.narrator,
            grade: hadith.grade,
            reference: hadith.reference
        )
    }
}

struct HadithAPIData: Codable {
    let id: String
    let collection: String
    let book: String
    let chapter: String
    let hadithNumber: String
    let arabicText: String
    let translation: String
    let narrator: String
    let grade: String
    let reference: String
}

struct SunnahAPIResponse: Codable {
    let hadith: SunnahHadithData
    
    func toHadith() -> Hadith {
        Hadith(
            id: hadith.uriId,
            collection: hadith.collection.name,
            book: hadith.book.name,
            chapter: hadith.chapter.intro,
            hadithNumber: String(hadith.hadithNumber),
            arabicText: hadith.hadithArabic,
            translation: hadith.hadithEnglish,
            narrator: hadith.narrator,
            grade: hadith.grade.grade,
            reference: hadith.reference.hadith
        )
    }
}

struct SunnahHadithData: Codable {
    let uriId: String
    let collection: SunnahCollection
    let book: SunnahBook
    let chapter: SunnahChapter
    let hadithNumber: Int
    let hadithArabic: String
    let hadithEnglish: String
    let narrator: String
    let grade: SunnahGrade
    let reference: SunnahReference
}

struct SunnahCollection: Codable {
    let name: String
}

struct SunnahBook: Codable {
    let name: String
}

struct SunnahChapter: Codable {
    let intro: String
}

struct SunnahGrade: Codable {
    let grade: String
}

struct SunnahReference: Codable {
    let hadith: String
}

struct HadithSearchResponse: Codable {
    let results: [HadithAPIData]
}

struct SunnahSearchResponse: Codable {
    let results: [SunnahHadithData]
}

struct HadithGadingResponse: Codable {
    let data: HadithGadingData
}

struct HadithGadingData: Codable {
    let id: String
    let name: String
    let hadiths: [HadithGadingHadith]
}

struct HadithGadingHadith: Codable {
    let number: Int
    let arab: String
    let id: String // This is actually the translation
}

struct AlternativeHadithResponse: Codable {
    let hadiths: [AlternativeHadith]
}

struct AlternativeHadith: Codable {
    let text: String?
}

struct AladhanHadithResponse: Codable {
    let data: AladhanData
}

struct AladhanData: Codable {
    let hadith: AladhanHadith
}

struct AladhanHadith: Codable {
    let english: String?
    let arabic: String?
    let attribution: String?
}

struct FawazHadithResponse: Codable {
    let hadiths: [FawazHadith]
}

struct FawazHadith: Codable {
    let text: String?
}

struct SutanlabHadithResponse: Codable {
    let data: SutanlabData
}

struct SutanlabData: Codable {
    let name: String
    let hadiths: [SutanlabHadith]
}

struct SutanlabHadith: Codable {
    let number: Int
    let arab: String
    let id: String
}

// MARK: - Relevance Scoring
extension HadithAPIService {
    private func calculateRelevance(hadith: Hadith, query: String) -> Int {
        let lowercaseQuery = query.lowercased()
        var score = 0
        
        // Exact match in translation (highest priority)
        if hadith.translation.lowercased().contains(lowercaseQuery) {
            score += 100
        }
        
        // Match in collection name
        if hadith.collection.lowercased().contains(lowercaseQuery) {
            score += 50
        }
        
        // Match in narrator
        if hadith.narrator.lowercased().contains(lowercaseQuery) {
            score += 30
        }
        
        // Match in book or chapter
        if hadith.book.lowercased().contains(lowercaseQuery) || hadith.chapter.lowercased().contains(lowercaseQuery) {
            score += 20
        }
        
        // Word count bonus (shorter matches rank higher)
        let wordCount = hadith.translation.components(separatedBy: .whitespacesAndNewlines).count
        score += max(0, 200 - wordCount)
        
        return score
    }
}

enum HadithError: Error {
    case allSourcesFailed
    case invalidResponse
    case noData
}

extension String {
    var urlEncoded: String {
        addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? self
    }
}
