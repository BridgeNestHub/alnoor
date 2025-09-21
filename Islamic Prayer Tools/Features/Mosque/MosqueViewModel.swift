import Foundation
import CoreLocation
import Combine

class MosqueViewModel: ObservableObject {
    @Published var mosques: [Mosque] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showingAddMosque = false
    @Published var searchRadius: Double = 5.0 // miles
    @Published var newMosqueName = ""
    @Published var newMosqueAddress = ""
    @Published var newMosquePhone = ""
    @Published var newMosqueWebsite = ""
    
    private let apiService = APIService.shared
    private var cancellables = Set<AnyCancellable>()
    
    let radiusOptions: [Double] = [1, 2, 5, 10, 15, 25, 50] // miles
    
    func findNearbyMosques(coordinate: CLLocationCoordinate2D) {
        isLoading = true
        errorMessage = nil
        
        print("🔍 Searching for mosques at: \(coordinate.latitude), \(coordinate.longitude) within \(searchRadius) miles")
        
        // Use your working backend API
        searchBackendAPI(coordinate: coordinate)
    }
    
    private func searchBackendAPI(coordinate: CLLocationCoordinate2D) {
        let radiusInMeters = Int(searchRadius * 1609.34)
        let urlString = "https://salah-app-production.up.railway.app/api/maps/mosques/nearby?lat=\(coordinate.latitude)&lng=\(coordinate.longitude)&radius=\(radiusInMeters)"
        
        guard let url = URL(string: urlString) else {
            loadFallbackMosques(near: coordinate)
            return
        }
        
        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            if let error = error {
                print("⚠️ Backend API failed: \(error)")
                DispatchQueue.main.async {
                    self?.loadFallbackMosques(near: coordinate)
                }
                return
            }
            
            guard let data = data else {
                DispatchQueue.main.async {
                    self?.loadFallbackMosques(near: coordinate)
                }
                return
            }
            
            do {
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("🔍 Backend API Response: \(String(jsonString.prefix(500)))")
                }
                
                let jsonResponse = try JSONSerialization.jsonObject(with: data) as? [String: Any]
                
                guard let status = jsonResponse?["status"] as? String,
                      status == "OK",
                      let results = jsonResponse?["results"] as? [[String: Any]] else {
                    throw URLError(.cannotParseResponse)
                }
                
                print("📊 Total places found: \(results.count)")
                
                let mosques = results.compactMap { place -> Mosque? in
                    guard let placeId = place["place_id"] as? String,
                          let name = place["name"] as? String,
                          let geometry = place["geometry"] as? [String: Any],
                          let location = geometry["location"] as? [String: Any],
                          let lat = location["lat"] as? Double,
                          let lng = location["lng"] as? Double else {
                        return nil
                    }
                    
                    let mosqueCoordinate = CLLocationCoordinate2D(latitude: lat, longitude: lng)
                    let address = place["vicinity"] as? String ?? place["formatted_address"] as? String ?? "Address not available"
                    let rating = place["rating"] as? Double
                    let isOpen = (place["opening_hours"] as? [String: Any])?["open_now"] as? Bool
                    
                    return Mosque(
                        id: placeId,
                        name: name,
                        address: address,
                        coordinate: mosqueCoordinate,
                        distance: self?.calculateHaversineDistance(from: coordinate, to: mosqueCoordinate),
                        rating: rating,
                        isOpen: isOpen,
                        phoneNumber: nil,
                        website: nil
                    )
                }
                
                DispatchQueue.main.async {
                    print("✅ Found \(mosques.count) mosques from Backend API")
                    
                    let filteredMosques = mosques
                        .filter { ($0.distance ?? 0) <= (self?.searchRadius ?? 5.0) }
                        .sorted { ($0.distance ?? 0) < ($1.distance ?? 0) }
                    
                    if filteredMosques.isEmpty {
                        print("⚠️ No mosques within radius")
                        self?.loadFallbackMosques(near: coordinate)
                    } else {
                        self?.mosques = filteredMosques
                        self?.isLoading = false
                        self?.errorMessage = nil
                    }
                }
            } catch {
                print("⚠️ Failed to parse Backend API response: \(error)")
                DispatchQueue.main.async {
                    self?.loadFallbackMosques(near: coordinate)
                }
            }
        }.resume()
    }
    
    private func loadFallbackMosques(near coordinate: CLLocationCoordinate2D) {
        mosques = []
        isLoading = false
        errorMessage = "No mosques found. Please check your internet connection or try expanding your search radius."
    }
    
    // Haversine formula for accurate distance calculation
    private func calculateHaversineDistance(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let earthRadius = 3959.0 // Earth's radius in miles
        
        let lat1Rad = from.latitude * .pi / 180
        let lat2Rad = to.latitude * .pi / 180
        let deltaLatRad = (to.latitude - from.latitude) * .pi / 180
        let deltaLonRad = (to.longitude - from.longitude) * .pi / 180
        
        let a = sin(deltaLatRad / 2) * sin(deltaLatRad / 2) +
                cos(lat1Rad) * cos(lat2Rad) *
                sin(deltaLonRad / 2) * sin(deltaLonRad / 2)
        
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        
        return earthRadius * c
    }
}