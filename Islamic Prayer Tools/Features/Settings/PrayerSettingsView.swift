//
//  PrayerSettingsView.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import SwiftUI

struct PrayerSettingsView: View {
    @ObservedObject var settingsManager: SettingsManager
    
    var body: some View {
        Form {
            Section("Calculation Method") {
                Picker("Method", selection: $settingsManager.settings.prayer.calculationMethod) {
                    ForEach(CalculationMethod.allCases, id: \.self) { method in
                        Text(method.displayName).tag(method)
                    }
                }
            }
            
            Section("Madhab") {
                Picker("School of Thought", selection: $settingsManager.settings.prayer.madhab) {
                    ForEach(Madhab.allCases, id: \.self) { madhab in
                        Text(madhab.displayName).tag(madhab)
                    }
                }
            }
            
            Section("Notification Timing") {
                Picker("Notify", selection: $settingsManager.settings.prayer.notificationTiming) {
                    ForEach(NotificationTiming.allCases, id: \.self) { timing in
                        Text(timing.displayName).tag(timing)
                    }
                }
            }
        }
        .navigationTitle("Prayer Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct NotificationSettingsView: View {
    @ObservedObject var settingsManager: SettingsManager
    @ObservedObject private var notificationService = NotificationService.shared
    
    var body: some View {
        Form {
            Section("Notifications") {
                Toggle("Prayer Times", isOn: $settingsManager.settings.notifications.prayerNotifications)
                    .onChange(of: settingsManager.settings.notifications.prayerNotifications) { _, enabled in
                        if enabled {
                            notificationService.isEnabled = true
                        }
                    }
                Toggle("Friday Hadith", isOn: $settingsManager.settings.notifications.fridayHadith)
                Toggle("Islamic Events", isOn: $settingsManager.settings.notifications.islamicEvents)
            }
            
            Section("Quiet Hours") {
                Toggle("Enable Quiet Hours", isOn: $settingsManager.settings.notifications.quietHoursEnabled)
                
                if settingsManager.settings.notifications.quietHoursEnabled {
                    DatePicker("Start Time", selection: $settingsManager.settings.notifications.quietStartTime, displayedComponents: .hourAndMinute)
                    DatePicker("End Time", selection: $settingsManager.settings.notifications.quietEndTime, displayedComponents: .hourAndMinute)
                    
                    Text("Notifications will be silenced during quiet hours.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
    }
}