//
//  ContentSettingsView.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import SwiftUI

struct ContentSettingsView: View {
    @ObservedObject var settingsManager: SettingsManager
    
    var body: some View {
        Form {
            Section("Translation") {
                Picker("Preferred Translation", selection: $settingsManager.settings.content.preferredTranslation) {
                    ForEach(PreferredTranslation.allCases, id: \.self) { translation in
                        Text(translation.displayName).tag(translation)
                    }
                }
            }
            
            Section("Display Options") {
                Toggle("Show Arabic Text", isOn: $settingsManager.settings.content.showArabicText)
                Toggle("Show Transliteration", isOn: $settingsManager.settings.content.showTransliteration)
            }
            
            Section("Calendar") {
                Picker("Calendar Type", selection: $settingsManager.settings.content.calendarType) {
                    ForEach(CalendarType.allCases, id: \.self) { type in
                        Text(type.displayName).tag(type)
                    }
                }
            }
        }
        .navigationTitle("Content Preferences")
        .navigationBarTitleDisplayMode(.inline)
    }
}