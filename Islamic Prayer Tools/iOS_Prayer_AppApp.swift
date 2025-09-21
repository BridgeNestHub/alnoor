import SwiftUI
import CoreData
import BackgroundTasks
import UserNotifications 

@main
struct iOS_Prayer_AppApp: App {
    let persistenceController = PersistenceController.shared
    @StateObject private var notificationHandler = NotificationHandler()
    @StateObject private var locationManager = LocationManager()
    @StateObject private var prayerTimesViewModel = PrayerTimesViewModel()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(locationManager)
                .environmentObject(prayerTimesViewModel)
                .environmentObject(QiblaViewModel())
                .environmentObject(NotificationService.shared)
                .environmentObject(notificationHandler)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                    handleAppEnteringForeground()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    NotificationService.shared.setupAudioSessionIfNeeded()
                    // Ensure notifications are scheduled when app becomes active
                    scheduleNotificationsIfNeeded()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                    handleAppEnteringBackground()
                }
                .onReceive(locationManager.$locationInfo) { locationInfo in
                    // Auto-schedule notifications when location is available
                    if let locationInfo = locationInfo {
                        prayerTimesViewModel.fetchPrayerTimes(for: locationInfo)
                    }
                }
                .onAppear {
                    setupNotificationDelegate()
                    setupBackgroundTasks()
                    initializeApp()
                }
        }
    }
    
    private func handleAppEnteringForeground() {
        print("🔄 App entering foreground")
        
        if NotificationService.shared.isAthanPlaying {
            print("🔊 Athan is playing - continuing in foreground")
        }
        
        UNUserNotificationCenter.current().setBadgeCount(0, withCompletionHandler: nil)
        scheduleBackgroundAppRefresh()
        
        // Ensure notifications are scheduled when returning to foreground
        scheduleNotificationsIfNeeded()
    }
    
    private func handleAppEnteringBackground() {
        print("🔄 App entering background")
        
        scheduleBackgroundAppRefresh()
        
        if NotificationService.shared.isAthanPlaying {
            print("🔊 Keeping audio session active for background athan")
        }
        
        // Ensure notifications remain scheduled in background
        scheduleNotificationsIfNeeded()
    }
    
    private func scheduleBackgroundAppRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: "com.islamicprayertools.athan-playback")
        request.earliestBeginDate = Date(timeIntervalSinceNow: 5 * 60)
        
        do {
            try BGTaskScheduler.shared.submit(request)
            print("✅ Background app refresh scheduled")
        } catch {
            print("❌ Failed to schedule background app refresh: \(error)")
        }
    }
    
    private func setupBackgroundTasks() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: "com.islamicprayertools.athan-playback", using: nil) { task in
            self.handleBackgroundAppRefresh(task: task as! BGAppRefreshTask)
        }
    }
    
    private func handleBackgroundAppRefresh(task: BGAppRefreshTask) {
        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }
        
        // Ensure notifications are scheduled in background
        scheduleNotificationsIfNeeded()
        
        task.setTaskCompleted(success: true)
        scheduleBackgroundAppRefresh()
    }
    
    private func initializeApp() {
        // Request notification permissions immediately
        NotificationService.shared.requestPermission()
        
        // Start location services
        if locationManager.authorizationStatus == .notDetermined {
            locationManager.requestLocationPermission()
        } else if locationManager.authorizationStatus == .authorizedWhenInUse || locationManager.authorizationStatus == .authorizedAlways {
            locationManager.getCurrentLocation()
        }
    }
    
    private func scheduleNotificationsIfNeeded() {
        // Schedule notifications regardless of current tab or app state
        if let prayerData = prayerTimesViewModel.prayerData {
            NotificationService.shared.scheduleNotifications(for: prayerData.timings)
            print("🔔 Notifications scheduled from app level")
        } else if let locationInfo = locationManager.locationInfo {
            // Fetch prayer times and schedule notifications
            prayerTimesViewModel.fetchPrayerTimes(for: locationInfo)
            print("🔔 Fetching prayer times to schedule notifications")
        }
    }
}

extension NotificationService {
    func setupAudioSessionIfNeeded() {
        // Public method to setup audio session when needed
        setupAudioSession()
    }
}

class NotificationHandler: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published var selectedHadith: Hadith?
    @Published var showHadithDetail = false
    @Published var navigateToTab: Int?
    @Published var shouldNavigate = false
    @Published var pendingNavigation: PendingNavigation?
    
    enum PendingNavigation: Equatable {
        case prayerTimes
        case jumaHadith(Hadith)
        
        static func == (lhs: PendingNavigation, rhs: PendingNavigation) -> Bool {
            switch (lhs, rhs) {
            case (.prayerTimes, .prayerTimes):
                return true
            case (.jumaHadith(let lhsHadith), .jumaHadith(let rhsHadith)):
                return lhsHadith.id == rhsHadith.id
            default:
                return false
            }
        }
    }
    
    override init() {
        super.init()
        setupNotificationObservers()
    }
    
    private func setupNotificationObservers() {
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("NavigateToPrayerTimes"),
            object: nil,
            queue: .main
        ) { _ in
            self.navigateToTab = 0
            self.shouldNavigate = true
        }
        
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("ShowJumaHadith"),
            object: nil,
            queue: .main
        ) { notification in
            if let userInfo = notification.object as? [AnyHashable: Any] {
                let hadith = self.createHadithFromNotification(userInfo: userInfo)
                self.selectedHadith = hadith
                self.showHadithDetail = true
            }
        }
    }
    
    func handleNotificationTap(userInfo: [AnyHashable: Any]) {
        if let type = userInfo["type"] as? String {
            switch type {
            case "juma_reminder", "juma_reminder_test":
                let hadith = createHadithFromNotification(userInfo: userInfo)
                DispatchQueue.main.async {
                    self.pendingNavigation = .jumaHadith(hadith)
                    self.selectedHadith = hadith
                    self.showHadithDetail = true
                }
            case "prayer":
                DispatchQueue.main.async {
                    self.pendingNavigation = .prayerTimes
                    self.navigateToTab = 0
                    self.shouldNavigate = true
                    print("🔔 Navigating to Prayer Times tab from notification")
                }
            default:
                break
            }
        }
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let userInfo = response.notification.request.content.userInfo
        
        print("🔔 Notification tapped: \(userInfo)")
        
        if let type = userInfo["type"] as? String {
            switch type {
            case "juma_reminder", "juma_reminder_test":
                let hadith = createHadithFromNotification(userInfo: userInfo)
                DispatchQueue.main.async {
                    self.pendingNavigation = .jumaHadith(hadith)
                    self.selectedHadith = hadith
                    self.showHadithDetail = true
                    print("🔔 Juma notification - showing hadith detail")
                }
            case "prayer":
                DispatchQueue.main.async {
                    self.pendingNavigation = .prayerTimes
                    self.navigateToTab = 0
                    self.shouldNavigate = true
                    print("🔔 Prayer notification - navigating to Prayer Times")
                }
            default:
                break
            }
        }
        
        completionHandler()
    }
    
    private func createHadithFromNotification(userInfo: [AnyHashable: Any]) -> Hadith {
        guard let hadithId = userInfo["hadith_id"] as? String else {
            return createFallbackHadith()
        }
        
        // Get the full hadith collection from JumaService
        let jumaHadiths = JumaService.shared.getAllJumaHadiths()
        
        if let foundHadith = jumaHadiths.first(where: { $0.id == hadithId }) {
            return foundHadith
        }
        
        // Create hadith from notification userInfo if available
        return Hadith(
            id: hadithId,
            collection: "Friday Hadith",
            book: "Juma'a Collection",
            chapter: "Friday Reminder",
            hadithNumber: "1",
            arabicText: userInfo["hadith_arabic"] as? String ?? "",
            translation: userInfo["hadith_text"] as? String ?? "Friday reminder hadith",
            narrator: userInfo["hadith_narrator"] as? String ?? "Unknown",
            grade: "Authentic",
            reference: "Friday Collection"
        )
    }
    
    private func createFallbackHadith() -> Hadith {
        return Hadith(
            id: "juma-fallback",
            collection: "Friday Hadith",
            book: "Juma'a Collection",
            chapter: "Friday Reminder",
            hadithNumber: "1",
            arabicText: "",
            translation: "Friday reminder hadith",
            narrator: "Unknown",
            grade: "Authentic",
            reference: "Friday Collection"
        )
    }
}

extension iOS_Prayer_AppApp {
    private func setupNotificationDelegate() {
        UNUserNotificationCenter.current().delegate = notificationHandler
    }
}
