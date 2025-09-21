//
//  AudioSettingsView.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import SwiftUI

struct AudioSettingsView: View {
    @ObservedObject var settingsManager: SettingsManager
    @ObservedObject private var notificationService = NotificationService.shared
    
    var body: some View {
        Form {
            Section("Volume") {
                VStack {
                    HStack {
                        Text("Athan Volume")
                        Spacer()
                        Text("\(Int(settingsManager.settings.audio.athanVolume * 100))%")
                    }
                    Slider(value: $settingsManager.settings.audio.athanVolume, in: 0...1, step: 0.1)
                        .onChange(of: settingsManager.settings.audio.athanVolume) { _, newValue in
                            // Apply volume to notification service if available
                            // This would need integration with your audio system
                        }
                }
            }
            
            Section("Feedback") {
                Toggle("Vibration", isOn: $settingsManager.settings.audio.enableVibration)
            }
            
            Section("Quality") {
                Picker("Audio Quality", selection: $settingsManager.settings.audio.audioQuality) {
                    ForEach(AudioQuality.allCases, id: \.self) { quality in
                        Text(quality.displayName).tag(quality)
                    }
                }
            }
            
            Section("Test Audio") {
                Button(action: {
                    if notificationService.isAthanPlaying {
                        notificationService.stopAzan()
                    } else {
                        notificationService.playAzan()
                    }
                }) {
                    HStack {
                        Image(systemName: notificationService.isAthanPlaying ? "stop.circle.fill" : "play.circle.fill")
                        Text(notificationService.isAthanPlaying ? "Stop Test" : "Test Athan")
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(notificationService.isAthanPlaying ? .red : .blue))
                }
            }
        }
        .navigationTitle("Audio Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ReciterSettingsView: View {
    @ObservedObject var settingsManager: SettingsManager
    
    var body: some View {
        Form {
            Section("Athan Reciter") {
                ForEach(AthanReciter.allCases, id: \.self) { reciter in
                    HStack {
                        Text(reciter.displayName)
                        Spacer()
                        if settingsManager.settings.audio.athanReciter == reciter {
                            Image(systemName: "checkmark")
                                .foregroundColor(.blue)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        settingsManager.settings.audio.athanReciter = reciter
                    }
                }
            }
            
            Section("Quran Reciter") {
                HStack {
                    Text("Current Reciter")
                    Spacer()
                    Text(settingsManager.settings.audio.quranReciter)
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle("Reciters")
        .navigationBarTitleDisplayMode(.inline)
    }
}