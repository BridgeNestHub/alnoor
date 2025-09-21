import Foundation
import Combine
import CoreLocation



class PrayerTimesViewModel: ObservableObject {
    @Published var prayerData: PrayerData?
    @Published var prayers: [Prayer] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var currentPrayer: String?
    @Published var nextPrayer: (name: String, time: String)?
    @Published var timeUntilNext: String = ""
    @Published var selectedDate = Date()
    @Published var currentLocation: LocationInfo?
    
    private let apiService = APIService.shared
    private let notificationService = NotificationService.shared
    private var cancellables = Set<AnyCancellable>()
    private var timer: Timer?
    
    init() {
        startTimer()
        testAPIConnection()
        requestNotificationPermission()
        print("🔔 PrayerTimesViewModel initialized")
        
        // Ensure notifications are scheduled when prayer data is available
        $prayerData
            .compactMap { $0 }
            .sink { [weak self] prayerData in
                self?.notificationService.scheduleNotifications(for: prayerData.timings)
                print("📅 Auto-scheduled notifications when prayer data became available")
            }
            .store(in: &cancellables)
    }
    
    deinit {
        timer?.invalidate()
    }
    
    func fetchPrayerTimes(for location: LocationInfo, date: Date = Date()) {
        currentLocation = location
        selectedDate = date
        isLoading = true
        errorMessage = nil
        
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy"
        let dateString = formatter.string(from: date)
        
        print("🔍 Fetching prayer times for: \(location.formattedAddress)")
        print("📍 Coordinates: \(location.coordinate.latitude), \(location.coordinate.longitude)")
        print("📅 Date: \(dateString) (Selected: \(date))")
        
        apiService.fetchPrayerTimes(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            date: dateString,
            method: 2 // ISNA method
        )
        .sink(
            receiveCompletion: { [weak self] completion in
                DispatchQueue.main.async {
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = "API Error: \(error.localizedDescription)"
                        print("❌ Aladhan API failed: \(error)")
                        print("🔄 Trying fallback APIs...")
                        self?.tryFallbackAPIs(location: location, date: dateString)
                    }
                }
            },
            receiveValue: { [weak self] response in
                DispatchQueue.main.async {
                    print("✅ Prayer times API success for date \(dateString):")
                    print("📅 Received timings: Fajr=\(response.data.timings.Fajr), Dhuhr=\(response.data.timings.Dhuhr), Maghrib=\(response.data.timings.Maghrib)")
                    print("📅 Gregorian date: \(response.data.date.gregorian.day) \(response.data.date.gregorian.month.en) \(response.data.date.gregorian.year)")
                    self?.errorMessage = nil
                    self?.prayerData = response.data
                    self?.updatePrayers()
                    self?.updateCurrentPrayerInfo()
                    self?.scheduleNotifications()
                }
            }
        )
        .store(in: &cancellables)
    }
    
    func fetchPrayerTimes(for city: String) {
        isLoading = true
        errorMessage = nil
        
        apiService.fetchPrayerTimesByCity(city, method: 2) // ISNA method
            .sink(
                receiveCompletion: { [weak self] completion in
                    DispatchQueue.main.async {
                        self?.isLoading = false
                        if case .failure(let error) = completion {
                            self?.errorMessage = "Failed to fetch prayer times: \(error.localizedDescription)"
                            print("Prayer times error: \(error)")
                            // Load sample data for testing
                            self?.loadSamplePrayerTimes()
                        }
                    }
                },
                receiveValue: { [weak self] response in
                    DispatchQueue.main.async {
                        print("Prayer times received: \(response)")
                        self?.prayerData = response.data
                        self?.updatePrayers()
                        self?.updateCurrentPrayerInfo()
                        self?.scheduleNotifications()
                    }
                }
            )
            .store(in: &cancellables)
    }
    
    private func updatePrayers() {
        guard let timings = prayerData?.timings else { 
            print("No prayer timings available")
            return 
        }
        
        print("🔄 Updating prayers with timings for \(selectedDate):")
        print("Raw timings: \(timings)")
        
        let newPrayers = [
            Prayer(name: "Fajr", time: cleanTime(timings.Fajr), iqamaOffset: 25),
            Prayer(name: "Sunrise", time: cleanTime(timings.Sunrise)),
            Prayer(name: "Dhuhr", time: cleanTime(timings.Dhuhr), iqamaOffset: 20),
            Prayer(name: "Asr", time: cleanTime(timings.Asr), iqamaOffset: 20),
            Prayer(name: "Maghrib", time: cleanTime(timings.Maghrib), iqamaOffset: 10),
            Prayer(name: "Isha", time: cleanTime(timings.Isha), iqamaOffset: 15)
        ]
        
        prayers = newPrayers
        print("✅ Updated prayers: Fajr=\(prayers[0].time), Dhuhr=\(prayers[2].time), Maghrib=\(prayers[4].time)")
    }
    
    private func cleanTime(_ time: String) -> String {
        // Remove timezone and extra info, keep only HH:mm
        let components = time.components(separatedBy: " ")
        let cleanedTime = components.first ?? time
        print("🕐 Cleaned time: \(time) -> \(cleanedTime)")
        return cleanedTime
    }
    
    private func updateCurrentPrayerInfo() {
        guard let timings = prayerData?.timings else { return }
        
        currentPrayer = PrayerTimeCalculator.getCurrentPrayer(from: timings, for: selectedDate)
        nextPrayer = PrayerTimeCalculator.getNextPrayer(from: timings, for: selectedDate)
        timeUntilNext = PrayerTimeCalculator.timeUntilNextPrayer(from: timings, for: selectedDate)
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.updateCurrentPrayerInfo()
        }
    }
    
    func refreshPrayerTimes(for location: LocationInfo) {
        fetchPrayerTimes(for: location, date: selectedDate)
    }
    
    func goToPreviousDay() {
        selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
        if let location = currentLocation {
            fetchPrayerTimes(for: location, date: selectedDate)
        }
    }
    
    func goToNextDay() {
        selectedDate = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
        if let location = currentLocation {
            fetchPrayerTimes(for: location, date: selectedDate)
        }
    }
    
    func goToToday() {
        selectedDate = Date()
        if let location = currentLocation {
            fetchPrayerTimes(for: location, date: selectedDate)
        }
    }
    
    private func scheduleNotifications() {
        guard let timings = prayerData?.timings else { return }
        print("📅 Scheduling notifications from PrayerTimesViewModel")
        notificationService.scheduleNotifications(for: timings, prayers: prayers)
    }
    
    func requestNotificationPermission() {
        notificationService.requestPermission()
    }
    
    func testAPIConnection() {
        print("🔍 Testing API connection...")
        
        // Test with New York coordinates
        apiService.fetchPrayerTimes(
            latitude: 40.7128,
            longitude: -74.0060,
            method: 2
        )
        .sink(
            receiveCompletion: { completion in
                if case .failure(let error) = completion {
                    print("❌ API Test Failed: \(error)")
                } else {
                    print("✅ API Test Completed")
                }
            },
            receiveValue: { response in
                print("✅ API Test Success: \(response.data.timings)")
            }
        )
        .store(in: &cancellables)
    }
    
    private func tryFallbackAPIs(location: LocationInfo, date: String?) {
        // Try alternative API endpoints
        let fallbackURL = "https://api.pray.zone/v2/times/today.json?lat=\(location.coordinate.latitude)&lng=\(location.coordinate.longitude)"
        
        guard let url = URL(string: fallbackURL) else {
            loadSamplePrayerTimes()
            return
        }
        
        URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: PrayerTimesResponse.self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure = completion {
                        print("❌ All APIs failed, using sample data")
                        self?.loadSamplePrayerTimes()
                    }
                },
                receiveValue: { [weak self] response in
                    print("✅ Fallback API success")
                    self?.errorMessage = "Using fallback prayer times API"
                    self?.prayerData = response.data
                    self?.updatePrayers()
                    self?.updateCurrentPrayerInfo()
                    self?.scheduleNotifications()
                }
            )
            .store(in: &cancellables)
    }
    
    func loadSamplePrayerTimes() {
        print("⚠️ Loading sample prayer times - this should only happen if location/API fails")
        let sampleTimings = PrayerTimings(
            Fajr: "05:30",
            Sunrise: "07:15",
            Dhuhr: "12:45",
            Asr: "16:20",
            Maghrib: "19:30",
            Isha: "21:00"
        )
        
        let sampleDate = PrayerDate(
            hijri: HijriDate(
                day: "15",
                month: HijriMonth(en: "Ramadan"),
                year: "1445"
            ),
            gregorian: GregorianDate(
                day: "26",
                weekday: GregorianWeekday(en: "Tuesday"),
                month: GregorianMonth(en: "August"),
                year: "2025"
            )
        )
        
        prayerData = PrayerData(timings: sampleTimings, date: sampleDate)
        updatePrayers()
        updateCurrentPrayerInfo()
        scheduleNotifications()
        errorMessage = "Using sample prayer times - API unavailable. Check internet connection."
    }
}
