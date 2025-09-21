import SwiftUI
import CoreLocation
import Combine

struct PrayerTimesView: View {
    @EnvironmentObject var locationManager: LocationManager
    @StateObject private var viewModel = PrayerTimesViewModel()

    @State private var searchText = ""
    @State private var showingLocationSearch = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // Adaptive background
                ThemeColors.adaptiveGradient
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        locationHeader
                        
                        if let nextPrayer = viewModel.nextPrayer, Calendar.current.isDateInToday(viewModel.selectedDate) {
                            nextPrayerCard(nextPrayer: nextPrayer)
                        }
                        
                        if let prayerData = viewModel.prayerData {
                            islamicDateCard(prayerData: prayerData)
                        }
                        
                        dayNavigationControls
                        
                        prayerTimesGrid
                        refreshButton
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                }
            }
            .navigationTitle("🕌 Prayer Times")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.clear, for: .navigationBar)
            .refreshable {
                refreshPrayerTimes()
            }
        }
        .onAppear {
            setupInitialLocation()
        }
        .onReceive(locationManager.$locationInfo) { locationInfo in
            if let locationInfo = locationInfo {
                print("📍 Location received: \(locationInfo.formattedAddress)")
                viewModel.fetchPrayerTimes(for: locationInfo, date: viewModel.selectedDate)
            }
        }
        .sheet(isPresented: $showingLocationSearch) {
            LocationSearchView { location in
                locationManager.updateLocationInfo(location)
                viewModel.fetchPrayerTimes(for: location)
                showingLocationSearch = false
            }
        }
    }
    
    private var locationHeader: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "location.circle.fill")
                            .foregroundColor(.green)
                        Text("Current Location")
                            .font(.subheadline)
                            .foregroundColor(ThemeColors.secondaryText)
                    }
                    
                    Text(locationManager.locationInfo?.formattedAddress ?? "Getting location...")
                        .font(.title3)
                        .fontWeight(.medium)
                        .foregroundColor(ThemeColors.primaryText)
                        .lineLimit(2)
                }
                
                Spacer()
                
                Button(action: {
                    showingLocationSearch = true
                }) {
                    Image(systemName: "magnifyingglass.circle.fill")
                        .font(.title2)
                        .foregroundColor(.green)
                }
            }
            
            HStack {
                Button(action: {
                    locationManager.getCurrentLocation()
                    if let locationInfo = locationManager.locationInfo {
                        viewModel.fetchPrayerTimes(for: locationInfo, date: viewModel.selectedDate)
                    }
                }) {
                    HStack {
                        Image(systemName: "location.fill")
                        Text("Update Location")
                    }
                    .font(.caption)
                    .foregroundColor(.green)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(.green.opacity(0.2)))
                }
                
                Spacer()
                
                if locationManager.isLoading || viewModel.isLoading {
                    HStack {
                        ProgressView()
                            .scaleEffect(0.8)
                            .tint(.green)
                        Text("Loading...")
                            .font(.caption)
                            .foregroundColor(ThemeColors.secondaryText)
                    }
                }
            }
            
            if let errorMessage = locationManager.errorMessage ?? viewModel.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.orange)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    private func nextPrayerCard(nextPrayer: (name: String, time: String)) -> some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "moon.stars.fill")
                    .font(.title3)
                    .foregroundColor(.yellow)
                Text("Next Prayer")
                    .font(.title2)
                    .foregroundColor(.white)
                Spacer()
            }
            
            VStack(spacing: 12) {
                Text(nextPrayer.name)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text(PrayerTimeCalculator.convertTo12HourFormat(nextPrayer.time))
                    .font(.largeTitle)
                    .fontWeight(.semibold)
                    .foregroundColor(.green)
                
                if !viewModel.timeUntilNext.isEmpty && Calendar.current.isDateInToday(viewModel.selectedDate) {
                    HStack {
                        Image(systemName: "clock.fill")
                            .font(.subheadline)
                        Text("in \(viewModel.timeUntilNext)")
                            .font(.title3)
                    }
                    .foregroundColor(.white.opacity(0.9))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(.white.opacity(0.2)))
                }
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(
                    LinearGradient(
                        colors: [.green, .blue],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .shadow(color: .black.opacity(0.3), radius: 12, x: 0, y: 6)
    }
    
    private func islamicDateCard(prayerData: PrayerData) -> some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "calendar.badge.clock")
                    .font(.title3)
                    .foregroundColor(.orange)
                Text("Islamic Date")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
            }
            
            VStack(spacing: 6) {
                Text("\(prayerData.date.hijri.day) \(prayerData.date.hijri.month.en) \(prayerData.date.hijri.year) AH")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text("\(prayerData.date.gregorian.weekday.en), \(prayerData.date.gregorian.day) \(prayerData.date.gregorian.month.en) \(prayerData.date.gregorian.year)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    private var prayerTimesGrid: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "building.2.fill")
                    .font(.title3)
                    .foregroundColor(.green)
                Text("Prayer Times")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                Spacer()
            }
            
            PrayerTimesTable(prayers: viewModel.prayers)
        }
    }
    

    
    private var refreshButton: some View {
        Button(action: refreshPrayerTimes) {
            HStack {
                Image(systemName: "arrow.clockwise.circle.fill")
                Text("Refresh")
            }
            .font(.subheadline)
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Capsule().fill(.green))
        }
        .padding(.bottom, 20)
    }
    
    private func setupInitialLocation() {
        print("📍 Setting up initial location...")
        print("Current auth status: \(locationManager.authorizationStatus)")
        print("Has location: \(locationManager.location != nil)")
        print("Has locationInfo: \(locationManager.locationInfo != nil)")
        
        if locationManager.authorizationStatus == .notDetermined {
            print("🔒 Requesting location permission...")
            locationManager.requestLocationPermission()
        } else if locationManager.authorizationStatus == .denied || locationManager.authorizationStatus == .restricted {
            print("❌ Location denied, getting approximate location...")
            locationManager.getApproximateLocation()
        } else if locationManager.authorizationStatus == .authorizedWhenInUse || locationManager.authorizationStatus == .authorizedAlways {
            print("✅ Location authorized, getting current location...")
            locationManager.getCurrentLocation()
        }
        
        // Only load sample data after a longer delay and if still no location
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
            if self.viewModel.prayerData == nil && self.locationManager.locationInfo == nil {
                print("⚠️ No location after 10 seconds, loading sample data")
                self.viewModel.loadSamplePrayerTimes()
            }
        }
    }
    
    private func refreshPrayerTimes() {
        if let locationInfo = locationManager.locationInfo {
            viewModel.refreshPrayerTimes(for: locationInfo)
        } else {
            locationManager.getCurrentLocation()
        }
    }
    
    private var dayNavigationControls: some View {
        HStack {
            Button(action: {
                viewModel.goToPreviousDay()
            }) {
                HStack {
                    Image(systemName: "chevron.left.circle.fill")
                    Text("Prev")
                }
                .font(.subheadline)
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Capsule().fill(.blue))
            }
            
            Spacer()
            
            VStack(spacing: 4) {
                Text(formatSelectedDate())
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                if !Calendar.current.isDateInToday(viewModel.selectedDate) {
                    Button(action: {
                        viewModel.goToToday()
                    }) {
                        Text("Today")
                            .font(.caption)
                            .foregroundColor(.green)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(.green.opacity(0.2)))
                    }
                }
            }
            
            Spacer()
            
            Button(action: {
                viewModel.goToNextDay()
            }) {
                HStack {
                    Text("Next")
                    Image(systemName: "chevron.right.circle.fill")
                }
                .font(.subheadline)
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Capsule().fill(.blue))
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    private func formatSelectedDate() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        return formatter.string(from: viewModel.selectedDate)
    }
}

struct PrayerTimesTable: View {
    let prayers: [Prayer]
    
    private func prayerIcon(for name: String) -> String {
        switch name {
        case "Fajr": return "sunrise.fill"
        case "Sunrise": return "sun.max.fill"
        case "Dhuhr": return "sun.max.circle.fill"
        case "Asr": return "sun.min.fill"
        case "Maghrib": return "sunset.fill"
        case "Isha": return "moon.fill"
        default: return "clock.fill"
        }
    }
    
    private func prayerColor(for name: String) -> Color {
        switch name {
        case "Fajr": return .blue
        case "Sunrise": return .orange
        case "Dhuhr": return .yellow
        case "Asr": return .orange
        case "Maghrib": return .red
        case "Isha": return .purple
        default: return .green
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Prayer")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                Text("Athan")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                
                Text("Iqama")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(ThemeColors.cardBackground)
            
            // Prayer rows
            ForEach(prayers) { prayer in
                HStack {
                    HStack {
                        Image(systemName: prayerIcon(for: prayer.name))
                            .font(.title)
                            .foregroundColor(prayerColor(for: prayer.name))
                        Text(prayer.name)
                            .font(.title2)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    Text(PrayerTimeCalculator.convertTo12HourFormat(prayer.time))
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity)
                    
                    if let iqamaTime = prayer.iqamaTime {
                        Text(PrayerTimeCalculator.convertTo12HourFormat(iqamaTime))
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(.green)
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("-")
                            .font(.title2)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .background(ThemeColors.primaryBackground)
                
                if prayer.id != prayers.last?.id {
                    Divider()
                        .padding(.horizontal, 20)
                }
            }
        }
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
    }
}

struct LocationSearchView: View {
    @State private var searchText = ""
    @State private var suggestions: [PlaceSuggestion] = []
    @State private var isLoading = false
    @Environment(\.dismiss) private var dismiss
    let onLocationSelected: (LocationInfo) -> Void
    
    var body: some View {
        NavigationView {
            ZStack {
                ThemeColors.adaptiveGradient
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    SearchBar(text: $searchText, placeholder: "Search for a city...")
                        .onChange(of: searchText) { _, newValue in
                            searchPlaces(query: newValue)
                        }
                    
                    if isLoading {
                        HStack {
                            ProgressView()
                                .scaleEffect(0.8)
                                .tint(.green)
                            Text("Searching...")
                                .font(.subheadline)
                                .foregroundColor(ThemeColors.secondaryText)
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(.ultraThinMaterial)
                        )
                        .padding(.horizontal)
                    }
                    
                    if !suggestions.isEmpty {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(suggestions) { suggestion in
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack {
                                            Image(systemName: "location.circle.fill")
                                                .foregroundColor(.green)
                                                .font(.title3)
                                            
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(suggestion.mainText)
                                                    .font(.headline)
                                                    .foregroundColor(ThemeColors.primaryText)
                                                
                                                if let secondaryText = suggestion.secondaryText {
                                                    Text(secondaryText)
                                                        .font(.subheadline)
                                                        .foregroundColor(ThemeColors.secondaryText)
                                                }
                                            }
                                            
                                            Spacer()
                                            
                                            Image(systemName: "chevron.right")
                                                .foregroundColor(ThemeColors.secondaryText)
                                                .font(.caption)
                                        }
                                    }
                                    .padding()
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(.ultraThinMaterial)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .stroke(.white.opacity(0.2), lineWidth: 1)
                                            )
                                    )
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        selectPlace(suggestion)
                                    }
                                    .padding(.horizontal)
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    } else if suggestions.isEmpty && !searchText.isEmpty && !isLoading {
                        VStack(spacing: 16) {
                            Image(systemName: "location.slash")
                                .font(.system(size: 48))
                                .foregroundColor(ThemeColors.secondaryText)
                            
                            Text("No locations found")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(ThemeColors.primaryText)
                            
                            Text("Try searching for a different city or location")
                                .font(.subheadline)
                                .foregroundColor(ThemeColors.secondaryText)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(.ultraThinMaterial)
                        )
                        .padding(.horizontal)
                        
                        Spacer()
                    } else if searchText.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "magnifyingglass.circle")
                                .font(.system(size: 48))
                                .foregroundColor(.green)
                            
                            Text("Search for a location")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(ThemeColors.primaryText)
                            
                            Text("Start typing to find cities and locations worldwide")
                                .font(.subheadline)
                                .foregroundColor(ThemeColors.secondaryText)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(.ultraThinMaterial)
                        )
                        .padding(.horizontal)
                        
                        Spacer()
                    }
                }
            }
            .navigationTitle("🌍 Search Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.green)
                }
            }
        }
    }
    
    private func searchPlaces(query: String) {
        guard !query.isEmpty else {
            suggestions = []
            return
        }
        
        isLoading = true
        
        APIService.shared.searchPlaces(query)
            .sink(
                receiveCompletion: { completion in
                    isLoading = false
                    if case .failure(let error) = completion {
                        print("Search error: \(error)")
                    }
                },
                receiveValue: { places in
                    suggestions = places
                }
            )
            .store(in: &cancellables)
    }
    
    private func selectPlace(_ suggestion: PlaceSuggestion) {
        searchText = suggestion.mainText
        isLoading = true
        
        APIService.shared.getPlaceDetails(suggestion.placeId)
            .sink(
                receiveCompletion: { completion in
                    isLoading = false
                    if case .failure(let error) = completion {
                        print("Place details error: \(error)")
                    }
                },
                receiveValue: { placeDetails in
                    let locationInfo = LocationInfo(
                        coordinate: placeDetails.coordinate,
                        city: suggestion.mainText,
                        country: suggestion.secondaryText ?? "",
                        formattedAddress: placeDetails.formattedAddress
                    )
                    onLocationSelected(locationInfo)
                }
            )
            .store(in: &cancellables)
    }
    
    @State private var cancellables = Set<AnyCancellable>()
}

struct SearchBar: View {
    @Binding var text: String
    let placeholder: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.green)
                .font(.title3)
            
            TextField(placeholder, text: $text)
                .font(.body)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.words)
            
            if !text.isEmpty {
                Button(action: {
                    text = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(ThemeColors.secondaryText)
                        .font(.title3)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.green.opacity(0.3), lineWidth: 1)
                )
        )
        .padding(.horizontal)
        .padding(.top)
    }
}



#Preview {
    PrayerTimesView()
        .environmentObject(LocationManager())
}
