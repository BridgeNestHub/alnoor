//
//  NotificationService.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import Foundation
import UserNotifications
import AudioToolbox
import AVFoundation
import UIKit
import BackgroundTasks

class NotificationService: NSObject, ObservableObject {
    static let shared = NotificationService()
    
    @Published var isEnabled = true
    @Published var audioEnabled = true
    @Published var isAthanPlaying = false
    @Published var backgroundAudioEnabled = true
    
    private var audioPlayer: AVAudioPlayer?
    private var backgroundTaskIdentifier: UIBackgroundTaskIdentifier = .invalid
    private let impactFeedback = UIImpactFeedbackGenerator(style: .heavy)
    
    private override init() {
        super.init()
        setupAudioSession()
        checkNotificationStatus()
        setupNotificationDelegate()
        setupAudioInterruptionHandling()
    }
    

    
    private func setupAudioInterruptionHandling() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioInterruption),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
    }
    
    @objc private func handleAppWillEnterForeground() {
        // Re-setup audio session when app comes to foreground
        setupAudioSession()
    }
    
    @objc private func handleAppDidEnterBackground() {
        // Keep audio session active for background playback
        if backgroundAudioEnabled {
            try? AVAudioSession.sharedInstance().setActive(true)
        }
    }
    
    @objc private func handleAudioInterruption(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
            return
        }
        
        switch type {
        case .began:
            print("🔇 Audio interruption began")
        case .ended:
            print("🔊 Audio interruption ended - resuming if needed")
            if isAthanPlaying, let player = audioPlayer, !player.isPlaying {
                setupAudioSession()
                player.play()
                print("🔊 Resumed athan playback after interruption")
            }
        @unknown default:
            break
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        if backgroundTaskIdentifier != .invalid {
            UIApplication.shared.endBackgroundTask(backgroundTaskIdentifier)
        }
    }
    
    private func setupNotificationDelegate() {
        UNUserNotificationCenter.current().delegate = self
        setupNotificationCategories()
    }
    
    private func setupNotificationCategories() {
        let playAction = UNNotificationAction(
            identifier: "PLAY_ATHAN",
            title: "🔊 Play Athan",
            options: [.foreground]
        )
        
        let dismissAction = UNNotificationAction(
            identifier: "DISMISS",
            title: "❌ Dismiss",
            options: []
        )
        
        let silentAction = UNNotificationAction(
            identifier: "SILENT_MODE",
            title: "🔕 Silent",
            options: []
        )
        
        let prayerCategory = UNNotificationCategory(
            identifier: "PRAYER_NOTIFICATION",
            actions: [playAction, silentAction, dismissAction],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        
        UNUserNotificationCenter.current().setNotificationCategories([prayerCategory])
    }
    
    func setupAudioSession() {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playback, mode: .default, options: [.duckOthers])
            try audioSession.setActive(true)
            print("✅ Audio session configured")
        } catch {
            print("❌ Audio session setup failed: \(error)")
        }
    }
    
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge, .criticalAlert]) { [weak self] granted, error in
            DispatchQueue.main.async {
                self?.isEnabled = granted
                if let error = error {
                    print("❌ Notification permission error: \(error)")
                } else {
                    print(granted ? "✅ Notification permission granted" : "❌ Notification permission denied")
                    

                }
            }
        }
    }
    

    
    private func checkNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                let authorized = settings.authorizationStatus == .authorized
                self?.isEnabled = authorized
                
                print("🔔 Notification Status Check:")
                print("   Authorization: \(settings.authorizationStatus.rawValue) (\(authorized ? "Authorized" : "Not Authorized"))")
                print("   Alert Setting: \(settings.alertSetting.rawValue)")
                print("   Sound Setting: \(settings.soundSetting.rawValue)")
                print("   Badge Setting: \(settings.badgeSetting.rawValue)")
                print("   Critical Alert: \(settings.criticalAlertSetting.rawValue)")
                
                if !authorized && settings.authorizationStatus != .notDetermined {
                    print("⚠️ Notifications not authorized - user needs to enable in Settings")
                }
            }
        }
    }
    
    func scheduleNotifications(for prayerTimes: PrayerTimings, prayers: [Prayer] = []) {
        guard isEnabled else {
            print("❌ Notifications disabled - skipping scheduling")
            return
        }
        
        // Clear only prayer notifications, preserve Juma'a notifications
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let prayerNotificationIds = requests.compactMap { request in
                request.identifier.contains("_prayer") ? request.identifier : nil
            }
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: prayerNotificationIds)
            print("🗑️ Cleared \(prayerNotificationIds.count) old prayer notifications")
        }
        
        let prayerData = [
            ("Fajr", prayerTimes.Fajr),
            ("Dhuhr", prayerTimes.Dhuhr),
            ("Asr", prayerTimes.Asr),
            ("Maghrib", prayerTimes.Maghrib),
            ("Isha", prayerTimes.Isha)
        ]
        
        print("📅 Scheduling notifications for today's prayers:")
        for (name, timeString) in prayerData {
            let cleanTime = cleanTimeString(timeString)
            let prayer = prayers.first { $0.name == name }
            scheduleNotification(for: name, at: cleanTime, prayer: prayer)
            print("   \(name): \(cleanTime) (original: \(timeString))")
        }
        
        // Schedule Friday Juma'a reminder with hadith
        JumaService.shared.scheduleJumaNotificationWithHadith(dhuhrTime: cleanTimeString(prayerTimes.Dhuhr))
        
        // Verify scheduled notifications after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
                let prayerRequests = requests.filter { $0.identifier.contains("_prayer") }
                print("✅ VERIFICATION: Total prayer notifications scheduled: \(prayerRequests.count)")
                
                if prayerRequests.isEmpty {
                    print("❌ WARNING: NO PRAYER NOTIFICATIONS SCHEDULED!")
                    print("This indicates a problem with the scheduling logic.")
                } else {
                    for request in prayerRequests {
                        if let trigger = request.trigger as? UNCalendarNotificationTrigger {
                            let hour = trigger.dateComponents.hour ?? 0
                            let minute = trigger.dateComponents.minute ?? 0
                            print("   📋 \(request.identifier): \(String(format: "%02d:%02d", hour, minute))")
                        }
                    }
                }
                
                // Also check all notifications
                print("📋 All pending notifications: \(requests.count)")
                for request in requests {
                    print("   - \(request.identifier): \(request.content.title)")
                }
            }
        }
    }
    
    private func cleanTimeString(_ timeString: String) -> String {
        // Remove timezone info and keep only HH:mm format
        let components = timeString.components(separatedBy: " ")
        let timeOnly = components.first ?? timeString
        
        // Handle different time formats
        if timeOnly.contains(":") {
            let timeParts = timeOnly.components(separatedBy: ":")
            if timeParts.count >= 2 {
                let hour = timeParts[0]
                let minute = timeParts[1]
                return "\(hour):\(minute)"
            }
        }
        
        return timeOnly
    }
    

    

    
    private func schedulePreNotification(for prayer: String, at timeString: String) {
        guard let date = createDate(from: timeString) else { return }
        let preDate = date.addingTimeInterval(-30) // 30 seconds before prayer time
        
        let content = UNMutableNotificationContent()
        content.title = "\(prayer) Prayer Starting Soon"
        content.body = "Get ready for \(prayer) prayer in 30 seconds"
        content.sound = nil // Silent notification
        content.userInfo = ["prayer": prayer, "type": "pre-notification"]
        
        let calendar = Calendar.current
        let components = calendar.dateComponents([.hour, .minute, .second], from: preDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        
        let request = UNNotificationRequest(
            identifier: "\(prayer)_pre_prayer",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to schedule pre-notification for \(prayer): \(error)")
            } else {
                print("✅ Scheduled pre-notification for \(prayer)")
            }
        }
    }
    
    private func scheduleNotification(for prayer: String, at timeString: String, prayer prayerModel: Prayer? = nil) {
        guard let date = createDate(from: timeString) else { 
            print("❌ Failed to create date for \(prayer) at \(timeString)")
            return 
        }
        
        // Always use the base date for repeating notifications - iOS handles the scheduling
        scheduleNotificationForDate(prayer: prayer, date: date, timeString: timeString, prayerModel: prayerModel)
    }
    
    private func scheduleNotificationForDate(prayer: String, date: Date, timeString: String, prayerModel: Prayer? = nil) {
        let content = UNMutableNotificationContent()
        content.title = "🕌 \(prayer) Prayer Time"
        let athanTime = PrayerTimeCalculator.convertTo12HourFormat(timeString)
        content.body = "It's time for \(prayer) prayer. Allahu Akbar!\n🕰️ Athan: \(athanTime)"
        
        // Use critical alert level for prayer notifications
        content.interruptionLevel = .critical
        
        // Use 30-second athan sound for prayer notifications
        if let _ = Bundle.main.url(forResource: "athan_30sec", withExtension: "wav") {
            content.sound = UNNotificationSound(named: UNNotificationSoundName("athan_30sec.wav"))
            print("🔊 Using 30-second athan_30sec.wav for \(prayer)")
        } else if let _ = Bundle.main.url(forResource: "athan", withExtension: "caf") {
            content.sound = UNNotificationSound(named: UNNotificationSoundName("athan.caf"))
            print("🔊 Using athan.caf for \(prayer)")
        } else {
            content.sound = UNNotificationSound.default
            print("🔊 Fallback to default sound for \(prayer)")
        }
        
        content.userInfo = [
            "prayer": prayer,
            "playAthan": true,
            "timestamp": Date().timeIntervalSince1970,
            "type": "prayer"
        ]
        content.categoryIdentifier = "PRAYER_NOTIFICATION"
        content.badge = 1
        
        let calendar = Calendar.current
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        
        let request = UNNotificationRequest(
            identifier: "\(prayer)_prayer",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to schedule \(prayer): \(error)")
            } else {
                let formatter = DateFormatter()
                formatter.timeStyle = .short
                print("✅ Scheduled \(prayer) at \(formatter.string(from: date)) with critical alert")
            }
        }
    }
    
    private func createDate(from timeString: String) -> Date? {
        let cleanTime = cleanTimeString(timeString)
        let components = cleanTime.components(separatedBy: ":")
        guard components.count >= 2,
              let hours = Int(components[0]),
              let minutes = Int(components[1]) else {
            print("❌ Failed to parse time: \(timeString) -> \(cleanTime)")
            return nil
        }
        
        let calendar = Calendar.current
        var dateComponents = calendar.dateComponents([.year, .month, .day], from: Date())
        dateComponents.hour = hours
        dateComponents.minute = minutes
        dateComponents.second = 0
        
        let date = calendar.date(from: dateComponents)
        print("✅ Created date for \(timeString): \(date?.description ?? "nil")")
        return date
    }
    
    func playAzan() {
        guard audioEnabled else { return }
        
        print("🔊 Playing Athan (Manual Test)")
        
        setupAudioSession()
        
        // Use full athan for manual/in-app playback
        let athanFiles = [
            ("athan_full", "caf"),  // Full athan for in-app playback
            ("athan", "caf"),
            ("athan_converted", "m4a")
        ]
        
        var url: URL?
        for (name, ext) in athanFiles {
            if let foundURL = Bundle.main.url(forResource: name, withExtension: ext) {
                url = foundURL
                print("✅ Using \(name).\(ext) for manual athan")
                break
            }
        }
        
        guard let athanURL = url else {
            print("❌ No athan audio files found - using system sound")
            isAthanPlaying = true
            AudioServicesPlaySystemSound(1005)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                AudioServicesPlaySystemSound(1005)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                AudioServicesPlaySystemSound(1005)
                self.isAthanPlaying = false
            }
            return
        }
        
        do {
            audioPlayer?.stop()
            audioPlayer = try AVAudioPlayer(contentsOf: athanURL)
            audioPlayer?.delegate = self
            audioPlayer?.volume = 1.0
            audioPlayer?.prepareToPlay()
            
            isAthanPlaying = true
            startBackgroundTask()
            
            if audioPlayer?.play() == true {
                print("✅ Athan playing successfully")
            } else {
                print("❌ Failed to start athan playback - using system sound")
                isAthanPlaying = false
                endBackgroundTask()
                AudioServicesPlaySystemSound(1005)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    AudioServicesPlaySystemSound(1005)
                }
            }
        } catch {
            print("❌ Athan playback error: \(error) - using system sound")
            isAthanPlaying = false
            endBackgroundTask()
            AudioServicesPlaySystemSound(1005)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                AudioServicesPlaySystemSound(1005)
            }
        }
        
        impactFeedback.impactOccurred()
    }
    
    private func startBackgroundTask() {
        endBackgroundTask() // End any existing background task
        
        backgroundTaskIdentifier = UIApplication.shared.beginBackgroundTask(withName: "AthanPlayback") { [weak self] in
            self?.endBackgroundTask()
        }
    }
    
    private func endBackgroundTask() {
        if backgroundTaskIdentifier != .invalid {
            UIApplication.shared.endBackgroundTask(backgroundTaskIdentifier)
            backgroundTaskIdentifier = .invalid
        }
    }
    
    func stopAzan() {
        audioPlayer?.stop()
        isAthanPlaying = false
        endBackgroundTask()
        print("⏹️ Athan stopped manually")
    }
    

    

    

    
    private func playAthanAutomatically() {
        guard audioEnabled && backgroundAudioEnabled else { return }
        
        print("🔊 Auto-playing Athan for prayer time")
        
        startBackgroundTask()
        ensureAudioSessionForNotification()
        
        // Use full athan for automatic playback when app opens
        let athanFiles = [
            ("athan_full", "caf"),  // Full athan for app playback
            ("athan", "caf"),
            ("athan_converted", "m4a")
        ]
        
        var url: URL?
        for (name, ext) in athanFiles {
            if let foundURL = Bundle.main.url(forResource: name, withExtension: ext) {
                url = foundURL
                print("✅ Using \(name).\(ext) for automatic athan")
                break
            }
        }
        
        guard let athanURL = url else {
            print("❌ No athan audio files found for auto-play")
            isAthanPlaying = false
            endBackgroundTask()
            return
        }
        
        do {
            audioPlayer?.stop()
            audioPlayer = try AVAudioPlayer(contentsOf: athanURL)
            audioPlayer?.delegate = self
            audioPlayer?.volume = 1.0
            audioPlayer?.numberOfLoops = 0
            
            isAthanPlaying = true
            
            if audioPlayer?.prepareToPlay() == true && audioPlayer?.play() == true {
                print("✅ Athan playing automatically")
            } else {
                print("❌ Failed to start automatic athan playback")
                isAthanPlaying = false
                endBackgroundTask()
            }
        } catch {
            print("❌ Automatic athan playback error: \(error)")
            isAthanPlaying = false
            endBackgroundTask()
        }
    }
    
    private func ensureAudioSessionForNotification() {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playback, mode: .default, options: [.duckOthers, .allowBluetoothA2DP])
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
            print("✅ Audio session configured for notification athan")
        } catch {
            print("❌ Failed to configure audio session for notification: \(error)")
        }
    }
}

// MARK: - AVAudioPlayerDelegate
extension NotificationService: AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            self.isAthanPlaying = false
            self.endBackgroundTask()
            print("✅ Athan finished playing naturally")
        }
    }
    
    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        DispatchQueue.main.async {
            self.isAthanPlaying = false
            self.endBackgroundTask()
            print("❌ Athan decode error: \(error?.localizedDescription ?? "Unknown error")")
        }
    }
}

// MARK: - UNUserNotificationCenterDelegate
extension NotificationService: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        print("🔔 Notification received while app active: \(notification.request.content.title)")
        
        let userInfo = notification.request.content.userInfo
        
        if let type = userInfo["type"] as? String {
            if type == "prayer" {
                // Navigate to Prayer Times tab for prayer notifications
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: NSNotification.Name("NavigateToPrayerTimes"), object: nil)
                }
                
                if let prayer = userInfo["prayer"] as? String {
                    print("🕌 \(prayer) prayer time - navigating to Prayer Times and playing athan")
                    
                    // Ensure proper audio session setup
                    ensureAudioSessionForNotification()
                    
                    // Play full athan immediately when notification arrives
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        self.playAthanAutomatically()
                    }
                }
            } else if type == "juma_reminder" || type == "juma_reminder_test" {
                // Handle Juma'a notifications when app is active
                print("🕌 Juma'a reminder received while app active")
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: NSNotification.Name("ShowJumaHadith"), object: userInfo)
                }
            }
        }
        
        // Show notification with sound
        completionHandler([.banner, .list, .sound, .badge])
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        print("🔔 didReceive notification response: \(response.notification.request.content.title)")
        print("🔔 Action: \(response.actionIdentifier)")
        
        let userInfo = response.notification.request.content.userInfo
        
        // Handle navigation based on notification type - always navigate for prayer notifications
        if let type = userInfo["type"] as? String, type == "prayer" {
            // Always navigate to Prayer Times tab when prayer notification is tapped
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: NSNotification.Name("NavigateToPrayerTimes"), object: nil)
            }
        } else if let type = userInfo["type"] as? String, (type == "juma_reminder" || type == "juma_reminder_test") {
            // Notify app to show hadith detail
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: NSNotification.Name("ShowJumaHadith"), object: userInfo)
            }
        }
        
        switch response.actionIdentifier {
        case "PLAY_ATHAN", UNNotificationDefaultActionIdentifier:
            if let prayer = userInfo["prayer"] as? String {
                print("🔔 User tapped notification for \(prayer) - playing full athan")
                // Setup audio session and play full athan when user interacts
                setupAudioSession()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    self.playAzan()
                }
            }
        case "SILENT_MODE":
            print("🔔 User chose silent mode")
        case "DISMISS":
            print("🔔 Prayer notification dismissed")
        default:
            break
        }
        
        // Clear badge
        UNUserNotificationCenter.current().setBadgeCount(0) { _ in }
        
        completionHandler()
    }
    

}
