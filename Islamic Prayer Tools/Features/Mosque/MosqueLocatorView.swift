//
//  MosqueLocatorView.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/25/25.
//

import SwiftUI
import MapKit
import CoreLocation

struct MosqueLocatorView: View {
    @StateObject private var viewModel = MosqueViewModel()
    @EnvironmentObject var locationManager: LocationManager
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 0, longitude: 0),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    @State private var showingMosqueDetail = false
    @State private var selectedMosque: Mosque?
    @State private var showManualLocationEntry = false
    
    var body: some View {
        NavigationView {
            ZStack {
                ThemeColors.adaptiveGradient
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 16) {
                        locationHeaderCard
                        searchControlsCard
                        
                        if !viewModel.mosques.isEmpty {
                            mapCard
                        }
                        
                        mosqueListSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                }
            }
            .navigationTitle("🕌 Nearby Mosques")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.clear, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button("Manual Coordinates") {
                            showManualLocationEntry = true
                        }
                        Button("Add Mosque") {
                            viewModel.showingAddMosque = true
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(.green)
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: refreshLocation) {
                        Image(systemName: "location.fill")
                            .foregroundColor(.blue)
                    }
                }
            }
        }
        .onAppear {
            setupLocation()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            // Refresh view state when returning from Maps
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if let locationInfo = locationManager.locationInfo {
                    viewModel.findNearbyMosques(coordinate: locationInfo.coordinate)
                }
            }
        }
        .onReceive(locationManager.$locationInfo) { locationInfo in
            if let locationInfo = locationInfo {
                print("📍 Location received: \(locationInfo.formattedAddress)")
                updateRegion(for: locationInfo.coordinate)
                viewModel.findNearbyMosques(coordinate: locationInfo.coordinate)
            }
        }
        .sheet(isPresented: $showingMosqueDetail) {
            if let mosque = selectedMosque {
                MosqueDetailView(mosque: mosque)
            }
        }
        .sheet(isPresented: $showManualLocationEntry) {
            ManualLocationEntryView { coordinate in
                updateRegion(for: coordinate)
                viewModel.findNearbyMosques(coordinate: coordinate)
                showManualLocationEntry = false
            }
        }
        .sheet(isPresented: $viewModel.showingAddMosque) {
            AddMosqueView(viewModel: viewModel, currentLocation: locationManager.locationInfo?.coordinate)
        }
    }
    
    private var locationHeaderCard: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "location.circle.fill")
                            .foregroundColor(.green)
                        Text("Current Location")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Text(locationManager.locationInfo?.formattedAddress ?? "Getting location...")
                        .font(.title3)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                        .lineLimit(2)
                }
                
                Spacer()
                
                Button(action: refreshLocation) {
                    Image(systemName: "arrow.clockwise.circle.fill")
                        .font(.title2)
                        .foregroundColor(.green)
                }
            }
            
            if locationManager.isLoading || viewModel.isLoading {
                HStack {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(.green)
                    Text(locationManager.isLoading ? "Getting location..." : "Finding mosques...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            } else if let errorMessage = locationManager.errorMessage ?? viewModel.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                }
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
    
    private var mapCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "map.fill")
                    .foregroundColor(.blue)
                Text("Map View")
                    .font(.headline)
                    .fontWeight(.semibold)
                Spacer()
                Button(action: centerOnUserLocation) {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                        Text("Center")
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(.blue.opacity(0.1)))
                }
            }
            
            Map(position: .constant(MapCameraPosition.region(region))) {
                ForEach(viewModel.mosques) { mosque in
                    Annotation(mosque.name, coordinate: mosque.coordinate) {
                        Button(action: {
                            selectedMosque = mosque
                            showingMosqueDetail = true
                        }) {
                            VStack(spacing: 2) {
                                Image(systemName: "building.2.fill")
                                    .font(.title3)
                                    .foregroundColor(.white)
                                    .padding(8)
                                    .background(
                                        LinearGradient(
                                            colors: [.green, .green.opacity(0.8)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .clipShape(Circle())
                                    .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
                                
                                Text(mosque.name)
                                    .font(.caption2)
                                    .fontWeight(.medium)
                                    .foregroundColor(.primary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        Capsule()
                                            .fill(.ultraThinMaterial)
                                            .shadow(color: .black.opacity(0.1), radius: 2)
                                    )
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
            .frame(height: 180)
            .cornerRadius(12)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    private var mosqueListSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !viewModel.mosques.isEmpty {
                HStack {
                    Image(systemName: "building.2.fill")
                        .foregroundColor(.green)
                    Text("Nearby Mosques")
                        .font(.title2)
                        .fontWeight(.bold)
                    Spacer()
                    Text("\(viewModel.mosques.count)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(.green))
                }
            }
            
            if viewModel.mosques.isEmpty && !viewModel.isLoading {
                VStack(spacing: 20) {
                    Image(systemName: "building.2")
                        .font(.system(size: 64))
                        .foregroundColor(.gray.opacity(0.6))
                    
                    VStack(spacing: 8) {
                        Text("No mosques found")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                        
                        Text("Try expanding your search radius or check your location settings")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .lineLimit(3)
                    }
                    
                    Button("Expand Search") {
                        if viewModel.searchRadius < 25 {
                            viewModel.searchRadius = min(viewModel.searchRadius * 2, 25)
                            if let locationInfo = locationManager.locationInfo {
                                viewModel.findNearbyMosques(coordinate: locationInfo.coordinate)
                            }
                        }
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(.blue))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
                .padding(.horizontal, 20)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(.white.opacity(0.2), lineWidth: 1)
                        )
                )
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.mosques) { mosque in
                        MosqueRowView(mosque: mosque) {
                            selectedMosque = mosque
                            showingMosqueDetail = true
                        }
                    }
                }
            }
        }
    }
    
    private func setupLocation() {
        print("📍 Setting up mosque location...")
        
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
        
        // Fallback after delay if no location
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
            if self.locationManager.locationInfo == nil {
                print("⚠️ No location after 8 seconds, using default location")
                let defaultCoordinate = CLLocationCoordinate2D(latitude: 39.8283, longitude: -98.5795)
                self.updateRegion(for: defaultCoordinate)
                self.viewModel.findNearbyMosques(coordinate: defaultCoordinate)
            }
        }
    }
    
    private func refreshLocation() {
        locationManager.getCurrentLocation()
        if let locationInfo = locationManager.locationInfo {
            viewModel.findNearbyMosques(coordinate: locationInfo.coordinate)
        }
    }
    
    private func updateRegion(for coordinate: CLLocationCoordinate2D) {
        region = MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )
    }
    
    private func centerOnUserLocation() {
        if let locationInfo = locationManager.locationInfo {
            withAnimation {
                updateRegion(for: locationInfo.coordinate)
            }
        }
    }
    
    private var searchControlsCard: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "slider.horizontal.3")
                    .foregroundColor(.blue)
                Text("Search Radius")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Spacer()
                
                Picker("Radius", selection: $viewModel.searchRadius) {
                    ForEach(viewModel.radiusOptions, id: \.self) { radius in
                        Text("\(radius, specifier: "%.0f") mi")
                            .tag(radius)
                    }
                }
                .pickerStyle(MenuPickerStyle())
                .onChange(of: viewModel.searchRadius) { oldValue, newValue in
                    if let locationInfo = locationManager.locationInfo {
                        viewModel.findNearbyMosques(coordinate: locationInfo.coordinate)
                    }
                }
            }
            
            if !viewModel.mosques.isEmpty {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.caption)
                    Text("\(viewModel.mosques.count) mosques found")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Button("Refresh") {
                        if let locationInfo = locationManager.locationInfo {
                            viewModel.findNearbyMosques(coordinate: locationInfo.coordinate)
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(.blue.opacity(0.1)))
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

struct MosqueRowView: View {
    let mosque: Mosque
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                // Mosque Icon with gradient
                ZStack {
                    LinearGradient(
                        colors: [.green, .green.opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    
                    Image(systemName: "building.2.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                }
                
                // Mosque Info
                VStack(alignment: .leading, spacing: 6) {
                    Text(mosque.name)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .lineLimit(1)
                        .foregroundColor(.primary)
                    
                    Text(mosque.address)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                    
                    HStack(spacing: 16) {
                        if let distance = mosque.distance {
                            HStack(spacing: 4) {
                                Image(systemName: "location.fill")
                                    .font(.caption)
                                Text("\(distance, specifier: "%.1f") mi")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.blue)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(.blue.opacity(0.1)))
                        }
                        
                        if let rating = mosque.rating {
                            HStack(spacing: 4) {
                                Image(systemName: "star.fill")
                                    .font(.caption)
                                Text("\(rating, specifier: "%.1f")")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.orange)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(.orange.opacity(0.1)))
                        }
                        
                        if mosque.isOpen == true {
                            Text("Open")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.green)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(.green.opacity(0.1)))
                        }
                    }
                }
                
                Spacer()
                
                // Direction Button
                VStack(spacing: 8) {
                    Button(action: {
                        openDirections(to: mosque)
                    }) {
                        Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                            .font(.title3)
                            .foregroundColor(.white)
                            .frame(width: 36, height: 36)
                            .background(
                                LinearGradient(
                                    colors: [.blue, .blue.opacity(0.8)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .clipShape(Circle())
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Text("Directions")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(20)
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
        .buttonStyle(PlainButtonStyle())
    }
    
    private func openDirections(to mosque: Mosque) {
        let mapItem = MKMapItem(placemark: MKPlacemark(coordinate: mosque.coordinate))
        mapItem.name = mosque.name
        mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }
}

struct MosqueDetailView: View {
    let mosque: Mosque
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text(mosque.name)
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text(mosque.address)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        if let distance = mosque.distance {
                            Label("\(distance, specifier: "%.1f") miles away", systemImage: "location")
                                .font(.subheadline)
                                .foregroundColor(.blue)
                        }
                        
                        if let rating = mosque.rating {
                            Label("\(rating, specifier: "%.1f") rating", systemImage: "star.fill")
                                .font(.subheadline)
                                .foregroundColor(.orange)
                        }
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                
                // Actions
                VStack(spacing: 12) {
                    Button(action: openDirections) {
                        HStack {
                            Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                            Text("Get Directions")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(12)
                    }
                    
                    if let phoneNumber = mosque.phoneNumber {
                        Button(action: { callMosque(phoneNumber) }) {
                            HStack {
                                Image(systemName: "phone.fill")
                                Text("Call Mosque")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .cornerRadius(12)
                        }
                    }
                    
                    Button(action: shareMosque) {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                            Text("Share Location")
                        }
                        .font(.headline)
                        .foregroundColor(.blue)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(12)
                    }
                }
                
                if let website = mosque.website {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Website")
                            .font(.headline)
                        
                        Link(website, destination: URL(string: website)!)
                            .font(.subheadline)
                            .foregroundColor(.blue)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
            }
            .padding()
        }
        .navigationTitle("Mosque Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Done") {
                    dismiss()
                }
            }
        }
    }
    
    private func openDirections() {
        let mapItem = MKMapItem(placemark: MKPlacemark(coordinate: mosque.coordinate))
        mapItem.name = mosque.name
        mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }
    
    private func callMosque(_ phoneNumber: String) {
        if let url = URL(string: "tel://\(phoneNumber)") {
            UIApplication.shared.open(url)
        }
    }
    
    private func shareMosque() {
        let text = "\(mosque.name)\n\(mosque.address)\nhttps://maps.apple.com/?q=\(mosque.coordinate.latitude),\(mosque.coordinate.longitude)"
        
        let activityVC = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            window.rootViewController?.present(activityVC, animated: true)
        }
    }
}

#Preview {
    MosqueLocatorView()
        .environmentObject(LocationManager())
}

// MARK: - Manual Location Entry View
struct ManualLocationEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var latitudeText = ""
    @State private var longitudeText = ""
    @State private var errorMessage = ""
    
    let onLocationSelected: (CLLocationCoordinate2D) -> Void
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Enter coordinates manually")
                    .font(.headline)
                    .padding(.top)
                
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Latitude")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        TextField("e.g., 40.7128", text: $latitudeText)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .keyboardType(.decimalPad)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Longitude")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        TextField("e.g., -74.0060", text: $longitudeText)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .keyboardType(.decimalPad)
                    }
                }
                .padding(.horizontal)
                
                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(.horizontal)
                }
                
                Button("Search Mosques") {
                    validateAndSearch()
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(12)
                .padding(.horizontal)
                
                Text("Tip: You can find coordinates by searching for a location in Maps and copying the coordinates from the URL.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                Spacer()
            }
            .navigationTitle("Manual Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func validateAndSearch() {
        errorMessage = ""
        
        guard let latitude = Double(latitudeText),
              let longitude = Double(longitudeText) else {
            errorMessage = "Please enter valid numeric coordinates"
            return
        }
        
        guard latitude >= -90 && latitude <= 90 else {
            errorMessage = "Latitude must be between -90 and 90"
            return
        }
        
        guard longitude >= -180 && longitude <= 180 else {
            errorMessage = "Longitude must be between -180 and 180"
            return
        }
        
        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        onLocationSelected(coordinate)
    }
}

// MARK: - Add Mosque View
struct AddMosqueView: View {
    @ObservedObject var viewModel: MosqueViewModel
    @Environment(\.dismiss) private var dismiss
    let currentLocation: CLLocationCoordinate2D?
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    Text("Help others find this mosque")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .padding(.top)
                    
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Mosque Name *")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            TextField("Enter mosque name", text: $viewModel.newMosqueName)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Address *")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            TextField("Enter full address", text: $viewModel.newMosqueAddress)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Phone Number")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            TextField("(555) 123-4567", text: $viewModel.newMosquePhone)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .keyboardType(.phonePad)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Website")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            TextField("https://mosque-website.com", text: $viewModel.newMosqueWebsite)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .keyboardType(.URL)
                                .autocapitalization(.none)
                        }
                    }
                    .padding(.horizontal)
                    
                    if let errorMessage = viewModel.errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.horizontal)
                    }
                    
                    Button(action: {
                        // Mosque addition functionality would be implemented here
                        dismiss()
                    }) {
                        HStack {
                            if viewModel.isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                            }
                            Text("Add Mosque")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(viewModel.isLoading ? Color.gray : Color.green)
                        .cornerRadius(12)
                    }
                    .disabled(viewModel.isLoading || currentLocation == nil)
                    .padding(.horizontal)
                    
                    Text("* Required fields")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                }
            }
            .navigationTitle("Add Mosque")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}