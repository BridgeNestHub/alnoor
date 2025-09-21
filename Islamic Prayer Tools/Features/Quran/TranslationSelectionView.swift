import SwiftUI

struct TranslationSelectionView: View {
    @ObservedObject var viewModel: QuranViewModel
    @Environment(\.dismiss) private var dismiss

    
    var groupedTranslations: [String: [Translation]] {
        Dictionary(grouping: viewModel.availableTranslations) { $0.languageName }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                ThemeColors.adaptiveGradient
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header with search
                    VStack(spacing: 20) {
                        
                        // Selected translations section
                        if !viewModel.selectedTranslations.isEmpty {
                            HStack {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                        .font(.system(size: 14))
                                    Text("Selected")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                }
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(viewModel.selectedTranslations) { translation in
                                            compactTranslationChip(translation)
                                        }
                                    }
                                    .padding(.horizontal, 4)
                                }
                                
                                Text("\(viewModel.selectedTranslations.count)/\(Translation.maxTranslationsLimit)")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        Capsule()
                                            .fill(Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.1))
                                    )
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(ThemeColors.cardBackground)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(ThemeColors.tertiaryText.opacity(0.2), lineWidth: 1)
                                    )
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 20)
                    
                    // Available translations list
                    List {
                        ForEach(groupedTranslations.keys.sorted(), id: \.self) { language in
                            Section {
                                ForEach(groupedTranslations[language] ?? []) { translation in
                                    translationRow(translation)
                                        .listRowBackground(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(ThemeColors.cardBackground)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 12)
                                                        .stroke(ThemeColors.tertiaryText.opacity(0.2), lineWidth: 1)
                                                )
                                        )
                                        .listRowSeparator(.hidden)
                                        .padding(.vertical, 4)
                                }
                            } header: {
                                HStack {
                                    HStack(spacing: 8) {
                                        Circle()
                                            .fill(Color(red: 0.8, green: 0.6, blue: 0.2))
                                            .frame(width: 8, height: 8)
                                        Text(language)
                                            .font(.subheadline)
                                            .fontWeight(.bold)
                                            .foregroundColor(ThemeColors.primaryText)
                                    }
                                    Spacer()
                                    let count = groupedTranslations[language]?.count ?? 0
                                    Text("\(count) available")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .foregroundColor(ThemeColors.secondaryText)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(
                                            Capsule()
                                                .fill(ThemeColors.cardBackground)
                                        )
                                }
                                .padding(.vertical, 8)
                                .padding(.horizontal, 4)
                            }
                        }
                    }
                    .listStyle(PlainListStyle())
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("📖 Translations")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.clear, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.secondary)
                    .fontWeight(.medium)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                }
            }
        }
    }
    
    private func compactTranslationChip(_ translation: Translation) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text(translation.languageName)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                if viewModel.primaryTranslation.id == translation.id {
                    Image(systemName: "star.fill")
                        .font(.system(size: 8))
                        .foregroundColor(.yellow)
                }
                
                Spacer()
                
                Button(action: {
                    viewModel.removeTranslation(translation)
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.red)
                }
            }
            
            Text("by \(translation.authorName)")
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(minWidth: 120)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.blue.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                )
        )
    }
    
    private func selectedTranslationChip(_ translation: Translation) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(translation.name)
                    .font(.caption)
                    .fontWeight(.bold)
                    .lineLimit(1)
                    .foregroundColor(.primary)
                
                Text(translation.languageName)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
            }
            
            if viewModel.primaryTranslation.id == translation.id {
                Image(systemName: "star.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.yellow)
                    .shadow(color: .yellow.opacity(0.3), radius: 2)
            }
            
            Button(action: {
                viewModel.removeTranslation(translation)
            }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.red)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(
                    LinearGradient(
                        colors: viewModel.primaryTranslation.id == translation.id ? 
                            [Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.2), Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.1)] :
                            [Color.blue.opacity(0.15), Color.blue.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(
                            viewModel.primaryTranslation.id == translation.id ? 
                                Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.4) : 
                                Color.blue.opacity(0.3), 
                            lineWidth: 1.5
                        )
                )
        )
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
    
    private func translationRow(_ translation: Translation) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(translation.name)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(ThemeColors.primaryText)
                    .lineLimit(2)
                
                Text("by \(translation.authorName)")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(ThemeColors.secondaryText)
                    .lineLimit(1)
                
                HStack(spacing: 10) {
                    Text(translation.languageName)
                        .font(.caption)
                        .fontWeight(.bold)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.2), Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.1)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.3), lineWidth: 1)
                                )
                        )
                        .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                    
                    if viewModel.primaryTranslation.id == translation.id {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text("Primary")
                                .font(.caption2)
                                .fontWeight(.bold)
                        }
                        .foregroundColor(.yellow)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(Color.yellow.opacity(0.2))
                        )
                    }
                }
            }
            
            Spacer()
            
            VStack(spacing: 16) {
                if viewModel.selectedTranslations.contains(where: { $0.id == translation.id }) {
                    Button(action: {
                        viewModel.removeTranslation(translation)
                    }) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.system(size: 28, weight: .medium))
                            .shadow(color: .green.opacity(0.3), radius: 2)
                    }
                } else {
                    Button(action: {
                        viewModel.addTranslation(translation)
                    }) {
                        Image(systemName: "plus.circle")
                            .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                            .font(.system(size: 28, weight: .medium))
                            .shadow(color: Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.3), radius: 2)
                    }
                }
                
                if viewModel.selectedTranslations.contains(where: { $0.id == translation.id }) {
                    Button(action: {
                        viewModel.setPrimaryTranslation(translation)
                    }) {
                        Image(systemName: viewModel.primaryTranslation.id == translation.id ? "star.fill" : "star")
                            .foregroundColor(.yellow)
                            .font(.system(size: 20, weight: .medium))
                            .shadow(color: .yellow.opacity(0.3), radius: 2)
                    }
                }
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 16)
    }
}

#Preview {
    TranslationSelectionView(viewModel: QuranViewModel())
}