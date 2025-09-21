import SwiftUI
import Combine

struct ContentView: View {
    @State private var selectedTab = 0
    @EnvironmentObject var notificationHandler: NotificationHandler
    @StateObject private var globalSettingsManager = SettingsManager()
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Home/Prayer Times Tab
            Group {
                PrayerTimesView()
                    .environmentObject(LocationManager())
                    .environmentObject(NotificationService.shared)
            }
            .tabItem {
                Image(systemName: "clock")
                    .frame(width: 25, height: 25)
                Text("Prayer Times")
            }
            .tag(0)
            
            // Qibla Compass Tab
            Group {
                QiblaCompassView()
                    .environmentObject(LocationManager())
                    .environmentObject(QiblaViewModel())
            }
            .tabItem {
                Image(systemName: "safari")
                    .frame(width: 25, height: 25)
                Text("Qibla")
            }
            .tag(1)
            
            // Quran Tab
            QuranReaderView()
                .tabItem {
                    Image(systemName: "book")
                        .frame(width: 25, height: 25)
                    Text("Quran")
                }
                .tag(2)
            
            // Mosques Tab
            Group {
                MosqueLocatorView()
                    .environmentObject(LocationManager())
            }
            .tabItem {
                Image(systemName: "building.2")
                    .frame(width: 25, height: 25)
                Text("Mosques")
            }
            .tag(3)
            
            // More Tab
            MoreView()
                .environmentObject(globalSettingsManager)
                .tabItem {
                    Image(systemName: "ellipsis")
                        .frame(width: 25, height: 25)
                    Text("More")
                }
                .tag(4)
        }
        .accentColor(.blue)
        .onAppear {
            // Configure tab bar for iOS 18+ device compatibility
            let tabBarAppearance = UITabBarAppearance()
            tabBarAppearance.configureWithOpaqueBackground()
            
            UITabBar.appearance().standardAppearance = tabBarAppearance
            UITabBar.appearance().scrollEdgeAppearance = tabBarAppearance
        }
        .sheet(isPresented: $notificationHandler.showHadithDetail) {
            if let hadith = notificationHandler.selectedHadith {
                NavigationStack {
                    HadithDetailView(hadith: hadith)
                        .navigationTitle("Friday Hadith")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .navigationBarTrailing) {
                                Button("Done") {
                                    notificationHandler.showHadithDetail = false
                                }
                            }
                        }
                }
            }
        }
        .onChange(of: notificationHandler.shouldNavigate) { _, shouldNavigate in
            if shouldNavigate {
                handleNotificationNavigation()
            }
        }
        .onChange(of: notificationHandler.pendingNavigation) { _, pendingNavigation in
            if let navigation = pendingNavigation {
                handlePendingNavigation(navigation)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("NavigateToPrayerTimes"))) { _ in
            withAnimation(.easeInOut(duration: 0.3)) {
                selectedTab = 0
            }
            print("🔔 Direct navigation to Prayer Times from notification center")
        }
        .onAppear {
            if let navigation = notificationHandler.pendingNavigation {
                handlePendingNavigation(navigation)
            }
        }
    }
}

struct MoreView: View {
    @EnvironmentObject var settingsManager: SettingsManager
    
    var body: some View {
        NavigationStack {
            List {
                Section("Content") {
                    NavigationLink(destination: IslamicGuideView()) {
                        HStack {
                            Image(systemName: "book.pages.fill")
                                .foregroundColor(.blue)
                                .frame(width: 24, height: 24)
                            Text("Islamic Guide")
                                .foregroundColor(ThemeColors.primaryText)
                            Spacer()
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    
                    NavigationLink(destination: HadithReaderView()) {
                        HStack {
                            Image(systemName: "text.book.closed")
                                .foregroundColor(.brown)
                                .frame(width: 24, height: 24)
                            Text("Hadith")
                                .foregroundColor(ThemeColors.primaryText)
                            Spacer()
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    
                    NavigationLink(destination: EventsView()) {
                        HStack {
                            Image(systemName: "calendar")
                                .foregroundColor(.orange)
                                .frame(width: 24, height: 24)
                            Text("Islamic Calendar")
                                .foregroundColor(ThemeColors.primaryText)
                            Spacer()
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                }
                
                Section("App") {
                    NavigationLink(destination: SettingsView().environmentObject(settingsManager)) {
                        HStack {
                            Image(systemName: "gear")
                                .foregroundColor(.gray)
                                .frame(width: 24, height: 24)
                            Text("Settings")
                                .foregroundColor(ThemeColors.primaryText)
                            Spacer()
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    
                    NavigationLink(destination: AboutView()) {
                        HStack {
                            Image(systemName: "info.circle")
                                .foregroundColor(.blue)
                                .frame(width: 24, height: 24)
                            Text("About")
                                .foregroundColor(ThemeColors.primaryText)
                            Spacer()
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    
                    NavigationLink(destination: ContactView()) {
                        HStack {
                            Image(systemName: "envelope")
                                .foregroundColor(.green)
                                .frame(width: 24, height: 24)
                            Text("Contact")
                                .foregroundColor(ThemeColors.primaryText)
                            Spacer()
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                }
            }
            .background(ThemeColors.cardBackground)
            .navigationTitle("More")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}



struct IslamicCalendarView: View {
    var body: some View {
        VStack {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            Text("Islamic Calendar")
                .font(.title2)
                .padding()
            Text("View Hijri dates and Islamic holidays")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .navigationTitle("Islamic Calendar")
    }
}

struct SettingsView: View {
    @ObservedObject private var notificationService = NotificationService.shared
    @StateObject private var viewModel = PrayerTimesViewModel()
    @EnvironmentObject var settingsManager: SettingsManager
    @State private var showResetAlert = false
    
    var body: some View {
        List {
            // Prayer Notifications Section
            Section("Prayer Notifications") {
                HStack {
                    Image(systemName: "bell.fill")
                        .foregroundColor(.yellow)
                    Text("Enable Notifications")
                        .foregroundColor(ThemeColors.primaryText)
                    Spacer()
                    Toggle("", isOn: $notificationService.isEnabled)
                        .onChange(of: notificationService.isEnabled) { _, enabled in
                            if enabled {
                                viewModel.requestNotificationPermission()
                            }
                        }
                }
                
                if notificationService.isEnabled {
                    HStack {
                        Image(systemName: "speaker.wave.2.fill")
                            .foregroundColor(.blue)
                        Text("Athan Audio")
                            .foregroundColor(ThemeColors.primaryText)
                        Spacer()
                        Toggle("", isOn: $notificationService.audioEnabled)
                    }
                    
                    Button(action: {
                        if notificationService.isAthanPlaying {
                            notificationService.stopAzan()
                        } else {
                            notificationService.playAzan()
                        }
                    }) {
                        HStack {
                            Image(systemName: notificationService.isAthanPlaying ? "stop.circle.fill" : "play.circle.fill")
                            Text(notificationService.isAthanPlaying ? "Stop" : "Test Athan")
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(notificationService.isAthanPlaying ? .red : .blue))
                    }
                }
            }
            
            // Display & Appearance Section
            Section("Display & Appearance") {
                NavigationLink(destination: DisplaySettingsView(settingsManager: settingsManager)) {
                    HStack {
                        Image(systemName: "paintbrush.fill")
                            .foregroundColor(.purple)
                        Text("Theme & Display")
                            .foregroundColor(ThemeColors.primaryText)
                    }
                }
                
                NavigationLink(destination: LanguageSettingsView(settingsManager: settingsManager)) {
                    HStack {
                        Image(systemName: "globe")
                            .foregroundColor(.blue)
                        Text("Language")
                            .foregroundColor(ThemeColors.primaryText)
                        Spacer()
                        Text(settingsManager.settings.display.language.displayName)
                            .foregroundColor(ThemeColors.secondaryText)
                    }
                }
            }
            
            // Audio & Recitation Section
            Section("Audio & Recitation") {
                NavigationLink(destination: AudioSettingsView(settingsManager: settingsManager)) {
                    HStack {
                        Image(systemName: "speaker.wave.3.fill")
                            .foregroundColor(.orange)
                        Text("Audio Settings")
                            .foregroundColor(ThemeColors.primaryText)
                    }
                }
            }
            
            // Prayer Settings Section
            Section("Prayer Settings") {
                NavigationLink(destination: NotificationSettingsView(settingsManager: settingsManager)) {
                    HStack {
                        Image(systemName: "bell.badge.fill")
                            .foregroundColor(.red)
                        Text("Notification Preferences")
                            .foregroundColor(ThemeColors.primaryText)
                    }
                }
            }
            
            // Content Settings Section
            Section("Content") {
                NavigationLink(destination: ContentSettingsView(settingsManager: settingsManager)) {
                    HStack {
                        Image(systemName: "book.fill")
                            .foregroundColor(.brown)
                        Text("Content Preferences")
                            .foregroundColor(ThemeColors.primaryText)
                    }
                }
            }
            
            // App Section
            Section("App") {
                Button(action: {
                    showResetAlert = true
                }) {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.orange)
                        Text("Reset to Defaults")
                            .foregroundColor(ThemeColors.primaryText)
                    }
                }
            }
        }
        .background(ThemeColors.cardBackground)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Reset Settings", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                settingsManager.resetToDefaults()
            }
        } message: {
            Text("This will reset all settings to their default values. This action cannot be undone.")
        }
    }
}

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Islamic Prayer Tools")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(ThemeColors.primaryText)
                
                Text("Version 1.0.0")
                    .font(.subheadline)
                    .foregroundColor(ThemeColors.secondaryText)
                
                Text("A comprehensive Islamic app providing accurate prayer times, Qibla direction, mosque locations, and daily Islamic content.")
                    .font(.body)
                    .foregroundColor(ThemeColors.primaryText)
                
                Text("Features")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(ThemeColors.primaryText)
                    .padding(.top)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("• Accurate prayer times based on your location")
                    Text("• Qibla compass with device orientation")
                    Text("• Nearby mosque locator")
                    Text("• Quran verses and Hadith")
                    Text("• Islamic calendar and events")
                    Text("• Customizable settings and notifications")
                }
                .font(.body)
                .foregroundColor(ThemeColors.primaryText)
                
                Spacer()
            }
            .padding()
        }
        .background(ThemeColors.cardBackground)
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ContactView: View {
    @State private var name = ""
    @State private var email = ""
    @State private var subject = ""
    @State private var message = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var isLoading = false
    @State private var cancellables = Set<AnyCancellable>()
    
    var body: some View {
        Form {
                Section("Contact Information") {
                    TextField("Full Name", text: $name)
                        .textContentType(.name)
                    
                    TextField("Email Address", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .autocapitalization(.none)
                }
                
                Section("Message Details") {
                    Picker("Subject", selection: $subject) {
                        Text("Select a topic...").tag("")
                        Text("Prayer Times Issue").tag("Prayer Times Issue")
                        Text("App Bug Report").tag("App Bug Report")
                        Text("Feature Request").tag("Feature Request")
                        Text("General Inquiry").tag("General Inquiry")
                        Text("Technical Support").tag("Technical Support")
                        Text("Feedback").tag("Feedback")
                        Text("Other").tag("Other")
                    }
                    
                    TextField("Your message...", text: $message, axis: .vertical)
                        .lineLimit(5, reservesSpace: true)
                }
                
                Section {
                    Button("Send Message") {
                        sendMessage()
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                    .disabled(name.isEmpty || email.isEmpty || subject.isEmpty || message.isEmpty || isLoading)
                    .opacity(isLoading ? 0.6 : 1.0)
                    .overlay {
                        if isLoading {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                }
                
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Other Ways to Reach Us")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(ThemeColors.primaryText)
                        
                        HStack {
                            Text("⏳")
                                .font(.title2)
                            Text("Coming Soon!")
                                .font(.subheadline)
                                .foregroundColor(ThemeColors.primaryText)
                        }
                        
                        // HStack {
                        //     Image(systemName: "envelope.fill")
                        //         .foregroundColor(.blue)
                        //     Text("balerobe6868@gmail.com")
                        //         .font(.subheadline)
                        //         .foregroundColor(ThemeColors.primaryText)
                        // }
                        
                        // HStack {
                        //     Image(systemName: "globe")
                        //         .foregroundColor(.blue)
                        //     Text("salah-app-production.up.railway.app")
                        //         .font(.subheadline)
                        //         .foregroundColor(ThemeColors.primaryText)
                        // }
                        
                        Text("We typically respond within 24-48 hours.")
                            .font(.caption)
                            .foregroundColor(ThemeColors.secondaryText)
                    }
                    .padding(.vertical, 8)
                }
            }
            .background(ThemeColors.cardBackground)
            .navigationTitle("Contact Us")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Message Status", isPresented: $showingAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
            }
    }
    
    private func sendMessage() {
        isLoading = true
        
        let submission = ContactSubmissionRequest(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            subject: subject,
            message: message.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        
        APIService.shared.submitContact(submission)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [self] completion in
                    isLoading = false
                    switch completion {
                    case .failure(let error):
                        alertMessage = "Failed to send message. Please check your internet connection and try again."
                        print("❌ Contact submission failed: \(error)")
                    case .finished:
                        break
                    }
                    showingAlert = true
                },
                receiveValue: { [self] _ in
                    alertMessage = "Thank you for your message! We'll get back to you soon, In Sha Allah."
                    // Clear form only on success
                    name = ""
                    email = ""
                    subject = ""
                    message = ""
                }
            )
            .store(in: &cancellables)
    }
}

extension ContentView {
    private func handleNotificationNavigation() {
        guard let tabIndex = notificationHandler.navigateToTab else { return }
        
        withAnimation(.easeInOut(duration: 0.3)) {
            selectedTab = tabIndex
        }
        
        print("🔔 Switched to tab \(tabIndex) from notification")
        
        notificationHandler.shouldNavigate = false
        notificationHandler.navigateToTab = nil
    }
    
    private func handlePendingNavigation(_ navigation: NotificationHandler.PendingNavigation) {
        switch navigation {
        case .prayerTimes:
            withAnimation(.easeInOut(duration: 0.3)) {
                selectedTab = 0
            }
            print("🔔 Navigated to Prayer Times from notification")
            
        case .jumaHadith(let hadith):
            print("🔔 Showing Juma hadith from notification")
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            notificationHandler.pendingNavigation = nil
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(NotificationHandler())
}
