import Foundation
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject {
    private let locationManager = CLLocationManager()
    
    @Published var location: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var locationInfo: LocationInfo?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private var cancellables = Set<AnyCancellable>()
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 328 // Update when moved 328 feet (100 meters equivalent)
    }
    
    func requestLocationPermission() {
        switch authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            // Guide user to settings and try IP fallback
            errorMessage = "Location access denied. Trying to get approximate location..."
            getApproximateLocation()
        case .authorizedWhenInUse, .authorizedAlways:
            startLocationUpdates()
        @unknown default:
            break
        }
    }
    
    func startLocationUpdates() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            requestLocationPermission()
            return
        }
        
        isLoading = true
        errorMessage = nil
        locationManager.startUpdatingLocation()
    }
    
    func stopLocationUpdates() {
        locationManager.stopUpdatingLocation()
        isLoading = false
    }
    
    func getCurrentLocation() {
        startLocationUpdates()
    }
    
    func updateLocationInfo(_ locationInfo: LocationInfo) {
        self.locationInfo = locationInfo
        self.location = CLLocation(
            latitude: locationInfo.coordinate.latitude,
            longitude: locationInfo.coordinate.longitude
        )
    }
    
    private func reverseGeocode(_ location: CLLocation) {
        let geocoder = CLGeocoder()
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, error in
            DispatchQueue.main.async {
                if let error = error {
                    self?.errorMessage = "Failed to get location details: \(error.localizedDescription)"
                    return
                }
                
                guard let placemark = placemarks?.first else {
                    self?.errorMessage = "No location details found"
                    return
                }
                
                let city = placemark.locality ?? placemark.subLocality ?? placemark.administrativeArea ?? "Unknown City"
                let country = placemark.country ?? "Unknown Country"
                let formattedAddress = [
                    placemark.locality,
                    placemark.administrativeArea,
                    placemark.country
                ].compactMap { $0 }.joined(separator: ", ")
                
                self?.locationInfo = LocationInfo(
                    coordinate: location.coordinate,
                    city: city,
                    country: country,
                    formattedAddress: formattedAddress.isEmpty ? "Current Location" : formattedAddress
                )
                
                self?.isLoading = false
            }
        }
    }
    
    // Get approximate location using IP (fallback)
    func getApproximateLocation() {
        isLoading = true
        errorMessage = nil
        
        guard let url = URL(string: "https://ipapi.co/json/") else {
            errorMessage = "Failed to get location"
            isLoading = false
            return
        }
        
        URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: IPLocationResponse.self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = "Failed to get approximate location: \(error.localizedDescription)"
                        // Ultimate fallback
                        self?.setFallbackLocation()
                    }
                },
                receiveValue: { [weak self] response in
                    let coordinate = CLLocationCoordinate2D(
                        latitude: response.latitude,
                        longitude: response.longitude
                    )
                    
                    self?.location = CLLocation(
                        latitude: coordinate.latitude,
                        longitude: coordinate.longitude
                    )
                    
                    let formattedAddress = [response.city, response.region, response.countryName]
                        .compactMap { $0 }
                        .joined(separator: ", ")
                    
                    self?.locationInfo = LocationInfo(
                        coordinate: coordinate,
                        city: response.city ?? "Unknown City",
                        country: response.countryName ?? "Unknown Country",
                        formattedAddress: formattedAddress
                    )
                }
            )
            .store(in: &cancellables)
    }
    
    private func setFallbackLocation() {
        // Default to New York as fallback
        let coordinate = CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060)
        location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        locationInfo = LocationInfo(
            coordinate: coordinate,
            city: "New York",
            country: "United States",
            formattedAddress: "New York, NY, USA"
        )
    }
}

// MARK: - CLLocationManagerDelegate
extension LocationManager: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        self.location = location
        reverseGeocode(location)
        stopLocationUpdates()
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.isLoading = false
            self.errorMessage = "Location error: \(error.localizedDescription)"
            // Try approximate location as fallback
            self.getApproximateLocation()
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        DispatchQueue.main.async {
            self.authorizationStatus = status
            
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                print("✅ Location permission granted, getting location...")
                self.startLocationUpdates()
            case .denied, .restricted:
                print("❌ Location permission denied, trying IP fallback...")
                self.errorMessage = "Location access denied. Getting approximate location..."
                self.getApproximateLocation()
            case .notDetermined:
                print("⏳ Location permission not determined yet")
                break
            @unknown default:
                break
            }
        }
    }
}

// MARK: - IP Location Response Model
private struct IPLocationResponse: Codable {
    let latitude: Double
    let longitude: Double
    let city: String?
    let region: String?
    let countryName: String?
    
    enum CodingKeys: String, CodingKey {
        case latitude, longitude, city, region
        case countryName = "country_name"
    }
}

// MARK: - LocationInfo Model
struct LocationInfo {
    let coordinate: CLLocationCoordinate2D
    let city: String
    let country: String
    let formattedAddress: String
}
