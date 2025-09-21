//
//  QiblaCompassView.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/25/25.
//

import SwiftUI
import CoreLocation

struct QiblaCompassView: View {
    @EnvironmentObject var locationManager: LocationManager
    @EnvironmentObject var qiblaViewModel: QiblaViewModel
    @State private var showingInfo = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Adaptive background
                ThemeColors.adaptiveGradient
                    .ignoresSafeArea(.container, edges: [.bottom, .horizontal])
                
                VStack(spacing: 20) {
                    // Status Header
                    statusHeader
                    
                    // Compass
                    compassView
                    
                    // Information Panel
                    informationPanel
                    
                    // Controls
                    controlButtons
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Qibla Compass")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.clear, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingInfo = true }) {
                        Image(systemName: "info.circle")
                    }
                }
            }
        }
        .onAppear {
            setupQibla()
            qiblaViewModel.refreshCompass()
        }
        .sheet(isPresented: $showingInfo) {
            QiblaInfoView()
        }
    }
    
    private var statusHeader: some View {
        VStack(spacing: 8) {
            if qiblaViewModel.needsCalibration {
                VStack(spacing: 4) {
                    Text("Compass Calibration Needed")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.orange)
                    Text("Move your device in a figure-8 pattern")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else if qiblaViewModel.isLoading || locationManager.isLoading {
                HStack {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("Getting location and compass...")
                        .font(.subheadline)
                        .foregroundColor(ThemeColors.secondaryText)
                }
            } else if let errorMessage = locationManager.errorMessage ?? qiblaViewModel.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
            } else {
                Text("Point your device towards the Kaaba")
                    .font(.subheadline)
                    .foregroundColor(ThemeColors.secondaryText)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var compassView: some View {
        ZStack {
            // Outer compass ring with gradient
            Circle()
                .stroke(
                    LinearGradient(
                        gradient: Gradient(colors: [.blue.opacity(0.3), .green.opacity(0.3)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 4
                )
                .frame(width: 280, height: 280)
            
            // Inner compass circle
            Circle()
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                .frame(width: 260, height: 260)
            
            // Compass Marks
            compassMarks
            
            // Degree Numbers
            degreeNumbers
            
            // Qibla Needle
            qiblaNeedle
            
            // Center Dot with accuracy indicator
            Circle()
                .fill(qiblaViewModel.getAccuracyColor())
                .frame(width: 12, height: 12)
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: 2)
                )
            
            // Degree Display with accuracy
            VStack {
                Spacer()
                VStack(spacing: 4) {
                    Text("\(Int(qiblaViewModel.qiblaDirection))°")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text(qiblaViewModel.getCompassAccuracy())
                        .font(.caption)
                        .foregroundColor(qiblaViewModel.getAccuracyColor())
                }
                .padding(.bottom, 40)
            }
        }
        .frame(width: 300, height: 300)
    }
    
    private var compassMarks: some View {
        ZStack {
            // Cardinal directions
            ForEach(["N", "E", "S", "W"], id: \.self) { direction in
                let angle = getAngleForDirection(direction)
                
                VStack {
                    Rectangle()
                        .fill(Color.primary)
                        .frame(width: 2, height: 20)
                    
                    Text(direction)
                        .font(.headline)
                        .fontWeight(.bold)
                        .offset(y: 10)
                    
                    Spacer()
                }
                .rotationEffect(.degrees(angle))
            }
            
            // Minor marks
            ForEach(0..<36) { i in
                let angle = Double(i * 10)
                if angle.truncatingRemainder(dividingBy: 90) != 0 {
                    Rectangle()
                        .fill(Color.gray)
                        .frame(width: 1, height: 10)
                        .offset(y: -135)
                        .rotationEffect(.degrees(angle))
                }
            }
        }
    }
    
    private var degreeNumbers: some View {
        ForEach([30, 60, 120, 150, 210, 240, 300, 330], id: \.self) { degree in
            Text("\(degree)")
                .font(.caption)
                .foregroundColor(.secondary)
                .offset(
                    x: 110 * cos((Double(degree) - 90) * .pi / 180),
                    y: 110 * sin((Double(degree) - 90) * .pi / 180)
                )
        }
    }
    
    private var qiblaNeedle: some View {
        ZStack {
            // Enhanced needle with gradient and shadow - starts from center
            Rectangle()
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [.green, .green.opacity(0.8), .green.opacity(0.6)]),
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 4, height: 110)
                .cornerRadius(2)
                .shadow(color: .green.opacity(0.3), radius: 2, x: 1, y: 1)
                .offset(y: -55)
            
            // Kaaba symbol at the tip with glow effect
            Text("🕋")
                .font(.title)
                .shadow(color: .green.opacity(0.5), radius: 3)
                .offset(y: -125)
        }
        .rotationEffect(.degrees(qiblaViewModel.compassRotation))
        .animation(.interpolatingSpring(stiffness: 100, damping: 15), value: qiblaViewModel.compassRotation)
    }
    
    private var informationPanel: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Qibla Direction")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(Int(qiblaViewModel.qiblaDirection))° \(qiblaViewModel.getDirectionText())")
                        .font(.headline)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Distance to Kaaba")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(Int(qiblaViewModel.distanceToKaaba * 0.621371)) mi")
                        .font(.headline)
                }
            }
            
            if let locationInfo = locationManager.locationInfo {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Your Location")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(locationInfo.formattedAddress)
                            .font(.subheadline)
                            .lineLimit(2)
                    }
                    Spacer()
                }
            }
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Compass Status")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    HStack {
                        Circle()
                            .fill(qiblaViewModel.getAccuracyColor())
                            .frame(width: 8, height: 8)
                        Text(qiblaViewModel.getCompassAccuracy())
                            .font(.subheadline)
                            .foregroundColor(qiblaViewModel.getAccuracyColor())
                    }
                }
                
                Spacer()
                
                if qiblaViewModel.headingAccuracy >= 0 {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Accuracy")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("±\(Int(qiblaViewModel.headingAccuracy))°")
                            .font(.subheadline)
                            .foregroundColor(qiblaViewModel.getAccuracyColor())
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var controlButtons: some View {
        HStack(spacing: 20) {
            Button(action: {
                locationManager.getCurrentLocation()
            }) {
                HStack {
                    Image(systemName: "location.fill")
                    Text("Refresh Location")
                }
                .font(.subheadline)
                .foregroundColor(.blue)
            }
            
            Button(action: {
                qiblaViewModel.refreshCompass()
            }) {
                HStack {
                    Image(systemName: qiblaViewModel.needsCalibration ? "exclamationmark.triangle" : "arrow.clockwise")
                    Text(qiblaViewModel.needsCalibration ? "Calibrate Now" : "Refresh Compass")
                }
                .font(.subheadline)
                .foregroundColor(qiblaViewModel.needsCalibration ? .orange : .blue)
            }
        }
    }
    
    private func setupQibla() {
        // Start compass immediately for faster response
        qiblaViewModel.startCompass()
        
        // Handle location in parallel
        if locationManager.location == nil {
            locationManager.requestLocationPermission()
        }
        
        // Calculate Qibla when location is available
        if let locationInfo = locationManager.locationInfo {
            qiblaViewModel.calculateQibla(from: locationInfo.coordinate)
        }
    }
    
    private func getAngleForDirection(_ direction: String) -> Double {
        switch direction {
        case "N": return 0
        case "E": return 90
        case "S": return 180
        case "W": return 270
        default: return 0
        }
    }
}

struct QiblaInfoView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("About Qibla")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("The Qibla is the direction that Muslims face when performing their prayers (Salah). It points towards the Kaaba in Mecca, Saudi Arabia, which is considered the holiest site in Islam.")
                        .font(.body)
                    
                    Text("How to Use")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .padding(.top)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("1. Allow location access for accurate direction")
                        Text("2. Hold your device flat and level")
                        Text("3. The green needle points towards the Kaaba")
                        Text("4. Calibrate compass if needed for better accuracy")
                    }
                    .font(.body)
                    
                    Text("Mathematical Foundation")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .padding(.top)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("• Uses precise Kaaba coordinates (21.4224779°, 39.8251832°)")
                        Text("• Spherical trigonometry for accurate bearing calculation")
                        Text("• Haversine formula for distance to Kaaba")
                        Text("• Circular averaging prevents compass jitter")
                        Text("• True north compensation when available")
                    }
                    .font(.body)
                    
                    Text("Tips for Accuracy")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .padding(.top)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("• Move away from metal objects and electronics")
                        Text("• Calibrate by moving device in figure-8 pattern")
                        Text("• Use outdoors for best GPS accuracy")
                        Text("• Hold device flat and level")
                        Text("• Ensure location services are enabled")
                        Text("• Green accuracy indicator means high precision")
                    }
                    .font(.body)
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Qibla Information")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                trailing: Button("Done") {
                    dismiss()
                }
            )
        }
    }
}

#Preview {
    QiblaCompassView()
        .environmentObject(LocationManager())
        .environmentObject(QiblaViewModel())
}
