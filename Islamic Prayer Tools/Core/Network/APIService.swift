import Foundation
import Combine
import CoreLocation

class APIService: ObservableObject {
    static let shared = APIService()
    
    private let baseURL = "https://salah-app-production.up.railway.app/api" // Node.js backend
    private let aladhanBaseURL = "https://api.aladhan.com/v1"
    
    private var cancellables = Set<AnyCancellable>()
    private var authToken: String?
    
    private init() {}
    
    func setAuthToken(_ token: String) {
        self.authToken = token
    }
    
    // MARK: - Authentication
    func login(email: String, password: String) -> AnyPublisher<AuthResponse, Error> {
        let url = URL(string: "\(baseURL)/auth/login")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = ["email": email, "password": password]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        return URLSession.shared.dataTaskPublisher(for: request)
            .map(\.data)
            .decode(type: AuthResponse.self, decoder: JSONDecoder())
            .handleEvents(receiveOutput: { [weak self] response in
                self?.authToken = response.token
            })
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    private func authenticatedRequest(url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        if let token = authToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }
    
    // MARK: - Prayer Times API (Aladhan API)
    func fetchPrayerTimes(latitude: Double, longitude: Double, date: String? = nil, method: Int = 2) -> AnyPublisher<PrayerTimesResponse, Error> {
        var urlString = "\(aladhanBaseURL)/timings"
        if let date = date {
            urlString += "/\(date)?latitude=\(latitude)&longitude=\(longitude)&method=\(method)"
        } else {
            urlString += "?latitude=\(latitude)&longitude=\(longitude)&method=\(method)"
        }
        
        guard let url = URL(string: urlString) else {
            return Fail(error: URLError(.badURL))
                .eraseToAnyPublisher()
        }
        
        print("🌐 API Request: \(urlString)")
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .handleEvents(
                receiveOutput: { data, response in
                    if let httpResponse = response as? HTTPURLResponse {
                        print("📊 HTTP Status: \(httpResponse.statusCode)")
                    }
                    print("📝 Response Data Size: \(data.count) bytes")
                    if let jsonString = String(data: data, encoding: .utf8) {
                        print("📝 Response: \(String(jsonString.prefix(200)))...")
                    }
                }
            )
            .map(\.data)
            .decode(type: PrayerTimesResponse.self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    func fetchPrayerTimesByCity(_ city: String, method: Int = 2) -> AnyPublisher<PrayerTimesResponse, Error> {
        let encodedCity = city.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? city
        let url = URL(string: "\(aladhanBaseURL)/timingsByCity?city=\(encodedCity)&method=\(method)")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: PrayerTimesResponse.self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - Events API
    func fetchEvents() -> AnyPublisher<[IslamicEvent], Error> {
        let url = URL(string: "\(baseURL)/api/public/events")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: APIResponse<[IslamicEvent]>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - Mosques API
    func fetchNearbyMosques(latitude: Double, longitude: Double, radius: Double = 10000) -> AnyPublisher<[Mosque], Error> {
        let url = URL(string: "\(baseURL)/api/mosques/nearby?lat=\(latitude)&lng=\(longitude)&radius=\(radius)")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: APIResponse<[Mosque]>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // Backend proxy for Google Places API (keeps API key secure)
    func fetchNearbyMosquesFromProxy(latitude: Double, longitude: Double, radius: Double) -> AnyPublisher<[Mosque], Error> {
        let url = URL(string: "\(baseURL)/api/maps/mosques/nearby?lat=\(latitude)&lng=\(longitude)&radius=\(radius)")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .handleEvents(
                receiveOutput: { data, response in
                    if let httpResponse = response as? HTTPURLResponse {
                        print("🏛️ Mosque API Status: \(httpResponse.statusCode)")
                    }
                    if let jsonString = String(data: data, encoding: .utf8) {
                        print("🏛️ Mosque API Response: \(String(jsonString.prefix(300)))")
                    }
                }
            )
            .map(\.data)
            .tryMap { data -> [Mosque] in
                // Try multiple response formats
                if let response = try? JSONDecoder().decode(MosqueProxyResponse.self, from: data) {
                    return response.mosques.map { place in
                        Mosque(
                            id: place.placeId,
                            name: place.name,
                            address: place.address,
                            coordinate: CLLocationCoordinate2D(
                                latitude: place.location.latitude,
                                longitude: place.location.longitude
                            ),
                            distance: nil,
                            rating: place.rating,
                            isOpen: place.isOpen,
                            phoneNumber: place.phoneNumber,
                            website: place.website
                        )
                    }
                }
                // Try direct array format
                else if let mosques = try? JSONDecoder().decode([MosquePlace].self, from: data) {
                    return mosques.map { place in
                        Mosque(
                            id: place.placeId,
                            name: place.name,
                            address: place.address,
                            coordinate: CLLocationCoordinate2D(
                                latitude: place.location.latitude,
                                longitude: place.location.longitude
                            ),
                            distance: nil,
                            rating: place.rating,
                            isOpen: place.isOpen,
                            phoneNumber: place.phoneNumber,
                            website: place.website
                        )
                    }
                }
                // If all parsing fails, throw error to trigger fallback
                else {
                    throw URLError(.cannotParseResponse)
                }
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // Places Autocomplete service
    func searchPlaces(_ query: String) -> AnyPublisher<[PlaceSuggestion], Error> {
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let url = URL(string: "\(baseURL)/maps/places/autocomplete?input=\(encodedQuery)")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: GooglePlacesResponse.self, decoder: jsonDecoder)
            .map { response in
                response.predictions.map { prediction in
                    PlaceSuggestion(
                        placeId: prediction.placeId,
                        description: prediction.description,
                        mainText: prediction.structuredFormatting?.mainText ?? prediction.description,
                        secondaryText: prediction.structuredFormatting?.secondaryText
                    )
                }
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // Get place details from place_id
    func getPlaceDetails(_ placeId: String) -> AnyPublisher<PlaceDetails, Error> {
        let url = URL(string: "\(baseURL)/maps/places/details?place_id=\(placeId)")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: GooglePlaceDetailsResponse.self, decoder: jsonDecoder)
            .map { response in
                PlaceDetails(
                    coordinate: CLLocationCoordinate2D(
                        latitude: response.result.geometry.location.lat,
                        longitude: response.result.geometry.location.lng
                    ),
                    formattedAddress: response.result.formattedAddress
                )
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // Geocoding service for address resolution
    func geocodeAddress(_ address: String) -> AnyPublisher<CLLocationCoordinate2D, Error> {
        let encodedAddress = address.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? address
        let url = URL(string: "\(baseURL)/api/maps/geocode?address=\(encodedAddress)")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: GeocodeResponse.self, decoder: jsonDecoder)
            .map { response in
                CLLocationCoordinate2D(
                    latitude: response.location.latitude,
                    longitude: response.location.longitude
                )
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - Quran API (placeholder)
    func fetchDailyVerse() -> AnyPublisher<Ayah, Error> {
        let url = URL(string: "\(baseURL)/api/quran/daily")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: APIResponse<Ayah>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - Hadith API (placeholder)
    func fetchDailyHadith() -> AnyPublisher<Hadith, Error> {
        let url = URL(string: "\(baseURL)/api/hadith/daily")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: APIResponse<Hadith>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - Contact API
    func submitContact(_ submission: ContactSubmissionRequest) -> AnyPublisher<Void, Error> {
        let url = URL(string: "\(baseURL)/public/contact")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        print("📧 Contact API URL: \(url.absoluteString)")
        
        do {
            request.httpBody = try JSONEncoder().encode(submission)
            print("📧 Contact submission: \(submission.name) - \(submission.subject)")
        } catch {
            print("❌ Failed to encode contact submission: \(error)")
            return Fail(error: error).eraseToAnyPublisher()
        }
        
        return URLSession.shared.dataTaskPublisher(for: request)
            .handleEvents(
                receiveOutput: { data, response in
                    if let httpResponse = response as? HTTPURLResponse {
                        print("📧 Contact API Status: \(httpResponse.statusCode)")
                    }
                    if let jsonString = String(data: data, encoding: .utf8) {
                        print("📧 Contact API Response: \(jsonString)")
                    }
                }
            )
            .tryMap { data, response -> Void in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                
                if httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
                    print("✅ Contact submission successful")
                    return ()
                } else {
                    print("❌ Contact submission failed with status: \(httpResponse.statusCode)")
                    throw URLError(.badServerResponse)
                }
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - Helper Properties
    private var jsonDecoder: JSONDecoder {
        let decoder = JSONDecoder()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        decoder.dateDecodingStrategy = .formatted(formatter)
        return decoder
    }
    
    // Helper method to handle manual coordinate entry
    func validateCoordinates(latitude: String, longitude: String) -> CLLocationCoordinate2D? {
        guard let lat = Double(latitude),
              let lng = Double(longitude),
              lat >= -90 && lat <= 90,
              lng >= -180 && lng <= 180 else {
            return nil
        }
        return CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }
}

// MARK: - Request Models
struct ContactSubmissionRequest: Codable {
    let name: String
    let email: String
    let subject: String
    let message: String
}

struct AuthResponse: Codable {
    let success: Bool
    let token: String
    let user: User
}

struct MosqueSubmission: Codable {
    let name: String
    let address: String
    let latitude: Double
    let longitude: Double
    let phone: String?
    let website: String?
}

// MARK: - Mosque Proxy Response Models
struct MosqueProxyResponse: Codable {
    let success: Bool?
    let mosques: [MosquePlace]
    let message: String?
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = try container.decodeIfPresent(Bool.self, forKey: .success)
        mosques = try container.decode([MosquePlace].self, forKey: .mosques)
        message = try container.decodeIfPresent(String.self, forKey: .message)
    }
}

struct MosquePlace: Codable {
    let placeId: String
    let name: String
    let address: String
    let location: MosqueCoordinate
    let rating: Double?
    let isOpen: Bool?
    let phoneNumber: String?
    let website: String?
    let photos: [String]?
    
    enum CodingKeys: String, CodingKey {
        case placeId = "place_id"
        case name, address, location, rating
        case isOpen = "is_open"
        case phoneNumber = "phone_number"
        case website, photos
    }
}

struct MosqueCoordinate: Codable {
    let latitude: Double
    let longitude: Double
}

struct GeocodeResponse: Codable {
    let success: Bool
    let location: MosqueCoordinate
    let formattedAddress: String
    
    enum CodingKeys: String, CodingKey {
        case success, location
        case formattedAddress = "formatted_address"
    }
}

// MARK: - Places Autocomplete Models
struct GooglePlacesResponse: Codable {
    let predictions: [GooglePrediction]
    let status: String
}

struct GooglePrediction: Codable, Identifiable {
    let id = UUID()
    let placeId: String
    let description: String
    let structuredFormatting: GoogleStructuredFormatting?
    
    enum CodingKeys: String, CodingKey {
        case placeId = "place_id"
        case description
        case structuredFormatting = "structured_formatting"
    }
}

struct GoogleStructuredFormatting: Codable {
    let mainText: String
    let secondaryText: String?
    
    enum CodingKeys: String, CodingKey {
        case mainText = "main_text"
        case secondaryText = "secondary_text"
    }
}

struct PlaceSuggestion: Identifiable {
    let id = UUID()
    let placeId: String
    let description: String
    let mainText: String
    let secondaryText: String?
}

struct GooglePlaceDetailsResponse: Codable {
    let result: GooglePlaceResult
    let status: String
}

struct GooglePlaceResult: Codable {
    let geometry: GoogleGeometry
    let formattedAddress: String
    
    enum CodingKeys: String, CodingKey {
        case geometry
        case formattedAddress = "formatted_address"
    }
}

struct GoogleGeometry: Codable {
    let location: GoogleLocation
}

struct GoogleLocation: Codable {
    let lat: Double
    let lng: Double
}

struct PlaceDetails {
    let coordinate: CLLocationCoordinate2D
    let formattedAddress: String
}

struct MosqueDetails: Codable {
    let placeId: String
    let name: String
    let address: String
    let location: MosqueCoordinate
    let rating: Double?
    let isOpen: Bool?
    let phoneNumber: String?
    let website: String?
    let photos: [String]?
    let openingHours: [String]?
    let reviews: [MosqueReview]?
    
    enum CodingKeys: String, CodingKey {
        case placeId = "place_id"
        case name, address, location, rating
        case isOpen = "is_open"
        case phoneNumber = "phone_number"
        case website, photos
        case openingHours = "opening_hours"
        case reviews
    }
}

struct MosqueReview: Codable {
    let author: String
    let rating: Int
    let text: String
    let time: Date
}







// MARK: - Additional API Methods
extension APIService {
    // MARK: - Hadith API
    func fetchHadithCollections() -> AnyPublisher<[HadithCollection], Error> {
        let url = URL(string: "\(baseURL)/hadith/collections")!
        
        return URLSession.shared.dataTaskPublisher(for: authenticatedRequest(url: url))
            .map(\.data)
            .decode(type: APIResponse<[HadithCollection]>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    func searchHadiths(_ query: String, collection: String? = nil) -> AnyPublisher<[Hadith], Error> {
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        var urlString = "\(baseURL)/hadith/search?q=\(encodedQuery)"
        if let collection = collection {
            urlString += "&collection=\(collection)"
        }
        let url = URL(string: urlString)!
        
        return URLSession.shared.dataTaskPublisher(for: authenticatedRequest(url: url))
            .map(\.data)
            .decode(type: APIResponse<[Hadith]>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    func fetchRandomHadith(collection: String? = nil) -> AnyPublisher<Hadith, Error> {
        var urlString = "\(baseURL)/hadith/random"
        if let collection = collection {
            urlString += "?collection=\(collection)"
        }
        let url = URL(string: urlString)!
        
        return URLSession.shared.dataTaskPublisher(for: authenticatedRequest(url: url))
            .map(\.data)
            .decode(type: APIResponse<Hadith>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - Quran API
    func fetchFeaturedVerses() -> AnyPublisher<[QuranVerse], Error> {
        let url = URL(string: "\(baseURL)/quran/verses/featured")!
        
        return URLSession.shared.dataTaskPublisher(for: authenticatedRequest(url: url))
            .map(\.data)
            .decode(type: APIResponse<[QuranVerse]>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    func searchQuranVerses(_ query: String) -> AnyPublisher<[QuranVerse], Error> {
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let url = URL(string: "\(baseURL)/quran/verses/search?q=\(encodedQuery)")!
        
        return URLSession.shared.dataTaskPublisher(for: authenticatedRequest(url: url))
            .map(\.data)
            .decode(type: APIResponse<[QuranVerse]>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - Events API
    func fetchUpcomingEvents() -> AnyPublisher<[Event], Error> {
        let url = URL(string: "\(baseURL)/events/upcoming")!
        
        return URLSession.shared.dataTaskPublisher(for: authenticatedRequest(url: url))
            .map(\.data)
            .decode(type: APIResponse<[Event]>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    func addMosque(_ mosque: MosqueSubmission) -> AnyPublisher<Mosque, Error> {
        let url = URL(string: "\(baseURL)/mosques")!
        var request = authenticatedRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(mosque)
        
        return URLSession.shared.dataTaskPublisher(for: request)
            .map(\.data)
            .decode(type: APIResponse<Mosque>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // Get mosque details with photos and additional info
    func getMosqueDetails(placeId: String) -> AnyPublisher<MosqueDetails, Error> {
        let url = URL(string: "\(baseURL)/api/maps/mosques/details?place_id=\(placeId)")!
        
        return URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: APIResponse<MosqueDetails>.self, decoder: jsonDecoder)
            .compactMap { $0.data }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
}
