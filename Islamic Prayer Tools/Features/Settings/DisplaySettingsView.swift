//
//  DisplaySettingsView.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import SwiftUI

struct DisplaySettingsView: View {
    @ObservedObject var settingsManager: SettingsManager
    
    var body: some View {
        Form {
            Section("Theme") {
                Picker("App Theme", selection: $settingsManager.settings.display.theme) {
                    ForEach(AppTheme.allCases, id: \.self) { theme in
                        Text(theme.displayName).tag(theme)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: settingsManager.settings.display.theme) { _, newTheme in
                    settingsManager.updateTheme(newTheme)
                }
            }
            
            Section("Text") {
                Picker("Font Size", selection: $settingsManager.settings.display.fontSize) {
                    ForEach(FontSize.allCases, id: \.self) { size in
                        Text(size.displayName).tag(size)
                    }
                }
                
                Picker("Arabic Font", selection: $settingsManager.settings.display.arabicFont) {
                    ForEach(ArabicFont.allCases, id: \.self) { font in
                        Text(font.displayName).tag(font)
                    }
                }
            }
            
            Section("Preview") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Sample English Text")
                        .font(.system(size: settingsManager.settings.display.fontSize.size))
                    
                    Text("بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ")
                        .font(.system(size: settingsManager.settings.display.fontSize.size + 2))
                        .environment(\.layoutDirection, .rightToLeft)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
                .animation(.easeInOut(duration: 0.2), value: settingsManager.settings.display.fontSize)
            }
        }
        .navigationTitle("Display Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

