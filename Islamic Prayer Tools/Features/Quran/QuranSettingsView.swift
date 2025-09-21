//
//  QuranSettingsView.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import SwiftUI

struct QuranSettingsView: View {
    @ObservedObject var preferencesManager = UserPreferencesManager.shared
    let reciters: [Reciter]
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
                        Text("Font Size")
                            .foregroundColor(ThemeColors.primaryText)
                        Spacer()
                        Slider(value: $preferencesManager.fontSize, in: 14...24, step: 1)
                            .frame(width: 120)
                        Text("\(Int(preferencesManager.fontSize))")
                            .foregroundColor(ThemeColors.primaryText)
                            .frame(width: 30)
                    }
                    
                    Toggle("Show Arabic Text", isOn: .constant(true))
                        .foregroundColor(ThemeColors.primaryText)
                    Toggle("Show Translation", isOn: $preferencesManager.showTranslation)
                        .foregroundColor(ThemeColors.primaryText)
                } header: {
                    Text("Display Settings")
                }
                
                Section {
                    Toggle("Auto Play Next Ayah", isOn: $preferencesManager.autoPlayEnabled)
                        .foregroundColor(ThemeColors.primaryText)
                    
                    Picker("Reciter", selection: $preferencesManager.selectedReciter) {
                        Text("Select Reciter").tag(nil as Reciter?)
                        ForEach(reciters) { reciter in
                            Text(reciter.name).tag(reciter as Reciter?)
                        }
                    }
                    .foregroundColor(ThemeColors.primaryText)
                } header: {
                    Text("Audio Settings")
                }
            }
            .background(ThemeColors.cardBackground)
            .navigationTitle("Quran Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
