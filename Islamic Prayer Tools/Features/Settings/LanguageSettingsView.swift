import SwiftUI

struct LanguageSettingsView: View {
    @ObservedObject var settingsManager: SettingsManager
    
    var body: some View {
        List {
            Section("Available Languages") {
                ForEach(AppLanguage.allCases, id: \.self) { language in
                    HStack {
                        Text(language.displayName)
                        Spacer()
                        if settingsManager.settings.display.language == language {
                            Image(systemName: "checkmark")
                                .foregroundColor(.blue)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        settingsManager.updateLanguage(language)
                    }
                }
            }
            
            Section {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundColor(.blue)
                    Text("More language options will come soon")
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle("Language")
        .navigationBarTitleDisplayMode(.inline)
    }
}