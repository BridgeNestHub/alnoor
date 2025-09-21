import Foundation
import SwiftUI
import CoreLocation
import Combine

class QiblaViewModel: NSObject, ObservableObject {
    private let locationManager = CLLocationManager()
    
    @Published var qiblaDirection: Double = 0
    @Published var compassRotation: Double = 0
    @Published var headingAccuracy: Double = -1
    @Published var needsCalibration = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var distanceToKaaba: Double = 0
    
    // Enhanced compass tracking
    @Published var compassAccuracyLevel: CompassAccuracy = .unknown
    @Published var isCompassStable = false
    
    // Kaaba coordinates (precise)
    private let kaabaCoordinate = CLLocationCoordinate2D(
        latitude: 21.4224779,
        longitude: 39.8251832
    )
    
    // Enhanced accuracy tracking
    private var headingReadings: [Double] = []
    private var accuracyReadings: [Double] = []
    private let maxHeadingReadings = 5
    private var baselineAccuracy: Double = 100.0
    private var interferenceDetected = false
    
    // Position consistency tracking
    private var positionHistory: [(heading: Double, accuracy: Double, timestamp: Date)] = []
    private let maxPositionHistory = 10
    
    // Stability tracking
    private var lastStableHeading: Double = 0
    private var stabilityTimer: Timer?
    private let stabilityCheckInterval: TimeInterval = 0.3
    private let stabilityThreshold: Double = 8.0
    
    // Dynamic accuracy thresholds
    private var excellentThreshold: Double = 5.0
    private var goodThreshold: Double = 15.0
    private var fairThreshold: Double = 30.0
    
    // Fast startup
    private var hasFirstReading = false
    private var startupTimer: Timer?
    private var calibrationRequested = false
    
    override init() {
        super.init()
        setupLocationManager()
    }
    
    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.headingFilter = 0.2 // Ultra responsive
        locationManager.headingOrientation = .portrait
        
        if CLLocationManager.headingAvailable() {
            print("✅ Heading available")
        } else {
            print("❌ Heading not available on this device")
            errorMessage = "Compass not available on this device"
        }
    }
    
    func startCompass() {
        guard CLLocationManager.headingAvailable() else {
            errorMessage = "Compass not available on this device"
            return
        }
        
        isLoading = true
        errorMessage = nil
        headingReadings.removeAll()
        isCompassStable = false
        hasFirstReading = false
        
        locationManager.startUpdatingHeading()
        
        // Start stability monitoring
        startStabilityMonitoring()
        
        // Aggressive startup timeout - show results faster
        startupTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { [weak self] _ in
            if self?.hasFirstReading == false {
                self?.isLoading = false
                self?.errorMessage = "Compass initialization slow. Try calibrating."
                self?.needsCalibration = true
            }
        }
        
        // Final timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in
            if self?.compassAccuracyLevel == .unknown {
                self?.isLoading = false
                self?.errorMessage = "Compass taking longer than expected. Try calibrating."
                self?.needsCalibration = true
            }
        }
    }
    
    func stopCompass() {
        locationManager.stopUpdatingHeading()
        stabilityTimer?.invalidate()
        startupTimer?.invalidate()
        isLoading = false
    }
    
    func refreshCompass() {
        stopCompass()
        
        // Reset all tracking
        headingReadings.removeAll()
        accuracyReadings.removeAll()
        isCompassStable = false
        hasFirstReading = false
        interferenceDetected = false
        baselineAccuracy = 100.0
        
        if !calibrationRequested {
            needsCalibration = false
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.startCompass()
        }
    }
    
    private func startStabilityMonitoring() {
        stabilityTimer = Timer.scheduledTimer(withTimeInterval: stabilityCheckInterval, repeats: true) { [weak self] _ in
            self?.checkCompassStability()
        }
    }
    
    private func checkCompassStability() {
        guard headingReadings.count >= 2 else { return } // Reduced from 3
        
        let recentReadings = Array(headingReadings.suffix(3)) // Reduced from 5
        let variance = calculateVariance(recentReadings)
        
        let wasStable = isCompassStable
        isCompassStable = variance <= stabilityThreshold
        
        // If compass just became stable, reduce loading state
        if isCompassStable && !wasStable {
            isLoading = false
        }
    }
    
    private func calculateVariance(_ readings: [Double]) -> Double {
        guard readings.count > 1 else { return 0 }
        
        // Handle circular nature of compass readings (0-360)
        let normalizedReadings = readings.map { reading in
            let diff = reading - readings[0]
            if diff > 180 {
                return reading - 360
            } else if diff < -180 {
                return reading + 360
            }
            return reading
        }
        
        let mean = normalizedReadings.reduce(0, +) / Double(normalizedReadings.count)
        let variance = normalizedReadings.map { pow($0 - mean, 2) }.reduce(0, +) / Double(normalizedReadings.count)
        return sqrt(variance)
    }
    
    private func smoothHeading(_ newHeading: Double, accuracy: Double) -> Double {
        headingReadings.append(newHeading)
        accuracyReadings.append(accuracy)
        
        if headingReadings.count > maxHeadingReadings {
            headingReadings.removeFirst()
            accuracyReadings.removeFirst()
        }
        
        // Detect magnetic interference
        detectMagneticInterference(accuracy)
        
        // If interference detected, use minimal smoothing
        if interferenceDetected {
            return headingReadings.count >= 2 ? 
                circularAverage(Array(headingReadings.suffix(2))) : newHeading
        }
        
        // Weighted average based on accuracy
        return weightedCircularAverage(headingReadings, accuracyReadings)
    }
    
    private func detectMagneticInterference(_ accuracy: Double) {
        if accuracyReadings.count >= 3 {
            let recentAccuracies = Array(accuracyReadings.suffix(3))
            let avgAccuracy = recentAccuracies.reduce(0, +) / Double(recentAccuracies.count)
            
            // Update baseline on good readings
            if accuracy > 0 && accuracy < 8 {
                baselineAccuracy = min(baselineAccuracy, accuracy)
            }
            
            // Detect interference
            let accuracyDrop = avgAccuracy > baselineAccuracy * 2.5
            let highVariance = recentAccuracies.max()! - recentAccuracies.min()! > 15
            let negativeAccuracy = accuracy < 0
            
            interferenceDetected = accuracyDrop || highVariance || negativeAccuracy
        }
    }
    
    private func validatePositionConsistency(_ heading: Double, _ accuracy: Double) {
        let now = Date()
        positionHistory.append((heading: heading, accuracy: accuracy, timestamp: now))
        
        // Keep only recent history
        positionHistory = positionHistory.filter { now.timeIntervalSince($0.timestamp) < 30 }
        if positionHistory.count > maxPositionHistory {
            positionHistory.removeFirst()
        }
        
        // Check for similar positions with different accuracies
        let currentHeading = heading
        let similarPositions = positionHistory.filter { abs(angleDifference($0.heading, currentHeading)) < 10 }
        
        if similarPositions.count >= 3 {
            let accuracies = similarPositions.map { $0.accuracy }.filter { $0 > 0 }
            if !accuracies.isEmpty {
                let avgAccuracy = accuracies.reduce(0, +) / Double(accuracies.count)
                let variance = accuracies.map { pow($0 - avgAccuracy, 2) }.reduce(0, +) / Double(accuracies.count)
                
                // If same position shows wildly different accuracies, there's interference
                if sqrt(variance) > 10 {
                    interferenceDetected = true
                }
            }
        }
    }
    
    private func angleDifference(_ angle1: Double, _ angle2: Double) -> Double {
        let diff = abs(angle1 - angle2)
        return min(diff, 360 - diff)
    }
    
    private func weightedCircularAverage(_ headings: [Double], _ accuracies: [Double]) -> Double {
        guard headings.count == accuracies.count, !headings.isEmpty else { return 0 }
        
        var totalWeight: Double = 0
        var weightedX: Double = 0
        var weightedY: Double = 0
        
        for i in 0..<headings.count {
            let weight = accuracies[i] > 0 ? 1.0 / (accuracies[i] + 1) : 0.1
            let radians = headings[i] * .pi / 180
            
            weightedX += cos(radians) * weight
            weightedY += sin(radians) * weight
            totalWeight += weight
        }
        
        let avgRadians = atan2(weightedY / totalWeight, weightedX / totalWeight)
        let avgDegrees = avgRadians * 180 / .pi
        return avgDegrees < 0 ? avgDegrees + 360 : avgDegrees
    }
    
    private func circularAverage(_ angles: [Double]) -> Double {
        guard !angles.isEmpty else { return 0 }
        
        let radians = angles.map { $0 * .pi / 180 }
        let x = radians.map { cos($0) }.reduce(0, +) / Double(angles.count)
        let y = radians.map { sin($0) }.reduce(0, +) / Double(angles.count)
        
        let avgRadians = atan2(y, x)
        let avgDegrees = avgRadians * 180 / .pi
        
        return avgDegrees < 0 ? avgDegrees + 360 : avgDegrees
    }
    
    func calculateQibla(from userLocation: CLLocationCoordinate2D) {
        let userLat = userLocation.latitude * .pi / 180
        let userLng = userLocation.longitude * .pi / 180
        let kaabaLat = kaabaCoordinate.latitude * .pi / 180
        let kaabaLng = kaabaCoordinate.longitude * .pi / 180
        
        let deltaLng = kaabaLng - userLng
        
        let y = sin(deltaLng) * cos(kaabaLat)
        let x = cos(userLat) * sin(kaabaLat) - sin(userLat) * cos(kaabaLat) * cos(deltaLng)
        
        let bearing = atan2(y, x)
        let qiblaDegrees = bearing * 180 / .pi
        
        qiblaDirection = qiblaDegrees < 0 ? qiblaDegrees + 360 : qiblaDegrees
        
        // Calculate distance using Haversine formula
        let earthRadius = 6371.0 // km
        let dLat = kaabaLat - userLat
        let dLng = deltaLng
        
        let a = sin(dLat/2) * sin(dLat/2) + cos(userLat) * cos(kaabaLat) * sin(dLng/2) * sin(dLng/2)
        let c = 2 * atan2(sqrt(a), sqrt(1-a))
        distanceToKaaba = earthRadius * c
        
        print("📍 Qibla calculated: \(Int(qiblaDirection))° (Distance: \(Int(distanceToKaaba))km)")
    }
    
    // MARK: - UI Helper Methods
    
    func getDirectionText() -> String {
        let directions = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
                         "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
        let index = Int((qiblaDirection + 11.25) / 22.5) % 16
        return directions[index]
    }
    
    func getCompassAccuracy() -> String {
        let baseStatus = switch compassAccuracyLevel {
        case .unknown: hasFirstReading ? "Calibrating..." : "Initializing..."
        case .poor: "Fair"
        case .fair: "Good"
        case .good: "Excellent"
        case .excellent: "Excellent"
        }
        
        if interferenceDetected {
            return "\(baseStatus) (Interference)"
        }
        
        return isCompassStable ? "\(baseStatus) (Stable)" : baseStatus
    }
    
    func getAccuracyColor() -> Color {
        if needsCalibration {
            return .orange
        }
        
        if interferenceDetected {
            return .red
        }
        
        switch compassAccuracyLevel {
        case .unknown: return .gray
        case .poor: return .orange
        case .fair: return .yellow
        case .good: return .green
        case .excellent: return .green
        }
    }
    
    private func updateCompassAccuracy(_ accuracy: Double) {
        headingAccuracy = accuracy
        
        // Adjust thresholds based on interference
        if interferenceDetected {
            excellentThreshold = 8.0
            goodThreshold = 25.0
            fairThreshold = 45.0
        } else {
            excellentThreshold = 5.0
            goodThreshold = 15.0
            fairThreshold = 30.0
        }
        
        if accuracy < 0 {
            compassAccuracyLevel = .unknown
            needsCalibration = !calibrationRequested
        } else if accuracy <= excellentThreshold {
            compassAccuracyLevel = .excellent
            needsCalibration = false
            calibrationRequested = false
        } else if accuracy <= goodThreshold {
            compassAccuracyLevel = .good
            needsCalibration = false
        } else if accuracy <= fairThreshold {
            compassAccuracyLevel = .fair
            needsCalibration = false
        } else {
            compassAccuracyLevel = .poor
            needsCalibration = !calibrationRequested && accuracy > 50
        }
    }
    
    func forceCalibration() {
        calibrationRequested = true
        needsCalibration = true
        errorMessage = "Move your device in a figure-8 pattern to calibrate the compass"
        
        // Reset for recalibration
        headingReadings.removeAll()
        accuracyReadings.removeAll()
        interferenceDetected = false
        baselineAccuracy = 100.0
        
        refreshCompass()
    }
    
    func getAccuracyTips() -> [String] {
        var tips: [String] = []
        
        if headingAccuracy < 0 {
            tips.append("Strong magnetic interference detected")
            tips.append("Move away from electronics and metal objects")
        } else if headingAccuracy > 20 {
            tips.append("Low compass accuracy - try these steps:")
            tips.append("• Move outdoors for better GPS signal")
            tips.append("• Calibrate compass with figure-8 motion")
            tips.append("• Keep device away from metal and electronics")
        } else if headingAccuracy > 8 {
            tips.append("Fair accuracy - for better precision:")
            tips.append("• Hold device flat and level")
            tips.append("• Move away from WiFi routers and speakers")
        }
        
        return tips
    }
}

// MARK: - CLLocationManagerDelegate
extension QiblaViewModel: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        if !hasFirstReading {
            hasFirstReading = true
            startupTimer?.invalidate()
        }
        
        let accuracy = newHeading.headingAccuracy
        let rawHeading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        
        // Enhanced smoothing with interference detection
        let smoothedHeading = smoothHeading(rawHeading, accuracy: accuracy)
        
        // Validate position consistency
        validatePositionConsistency(smoothedHeading, accuracy)
        
        // Update compass rotation
        let rotation = qiblaDirection - smoothedHeading
        compassRotation = rotation
        
        // Update accuracy with dynamic thresholds
        updateCompassAccuracy(accuracy)
        
        // Exit loading faster
        if isLoading && headingReadings.count >= 2 {
            isLoading = false
        }
        
        print("🧭 \(Int(smoothedHeading))° | ±\(Int(accuracy))° | Interference: \(interferenceDetected)")
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.errorMessage = "Compass error: \(error.localizedDescription)"
            self.isLoading = false
            self.needsCalibration = true
        }
    }
    
    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool {
        // Always show calibration when iOS suggests it
        DispatchQueue.main.async {
            self.needsCalibration = true
        }
        return true
    }
}

// MARK: - Compass Accuracy Levels
enum CompassAccuracy {
    case unknown
    case poor
    case fair
    case good
    case excellent
}
