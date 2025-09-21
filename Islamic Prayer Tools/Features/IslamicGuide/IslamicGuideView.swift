//
//  IslamicGuideView.swift
//  Islamic Prayer Tools
//

import SwiftUI

struct IslamicGuideView: View {
    @State private var selectedCategory: IslamicGuideCategory?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(IslamicGuideData.shared.categories) { category in
                        CategoryCard(category: category)
                    }
                }
                .padding()
            }
            .navigationTitle("Islamic Guide")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct CategoryCard: View {
    let category: IslamicGuideCategory
    
    var body: some View {
        NavigationLink(destination: CategoryDetailView(category: category)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: category.icon)
                        .font(.title2)
                        .foregroundColor(colorForCategory(category.color))
                        .frame(width: 32, height: 32)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(category.title)
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(ThemeColors.primaryText)
                        
                        Text("\(category.items.count) topics")
                            .font(.caption)
                            .foregroundColor(ThemeColors.secondaryText)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(ThemeColors.secondaryText)
                }
                
                // Preview of first few items
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(category.items.prefix(3))) { item in
                        HStack {
                            Image(systemName: item.icon)
                                .font(.caption)
                                .foregroundColor(colorForCategory(category.color))
                                .frame(width: 16)
                            
                            Text(item.title)
                                .font(.subheadline)
                                .foregroundColor(ThemeColors.secondaryText)
                            
                            Spacer()
                        }
                    }
                    
                    if category.items.count > 3 {
                        Text("and \(category.items.count - 3) more...")
                            .font(.caption)
                            .foregroundColor(ThemeColors.secondaryText)
                            .padding(.leading, 20)
                    }
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(ThemeColors.primaryBackground)
                    .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func colorForCategory(_ colorName: String) -> Color {
        switch colorName {
        case "blue": return .blue
        case "green": return .green
        case "purple": return .purple
        default: return .blue
        }
    }
}

struct CategoryDetailView: View {
    let category: IslamicGuideCategory
    
    var body: some View {
        List {
            ForEach(category.items) { item in
                NavigationLink(destination: ContentDetailView(item: item)) {
                    HStack {
                        Image(systemName: item.icon)
                            .foregroundColor(colorForCategory(category.color))
                            .frame(width: 24, height: 24)
                        
                        Text(item.title)
                            .font(.body)
                        
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.large)
    }
    
    private func colorForCategory(_ colorName: String) -> Color {
        switch colorName {
        case "blue": return .blue
        case "green": return .green
        case "purple": return .purple
        default: return .blue
        }
    }
}

struct ContentDetailView: View {
    let item: IslamicGuideItem
    
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                ForEach(item.content.sections) { section in
                    ContentSectionView(section: section)
                }
            }
            .padding()
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ContentSectionView: View {
    let section: ContentSection
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title = section.title {
                Text(title)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .padding(.bottom, 4)
            }
            
            ForEach(Array(section.content.enumerated()), id: \.offset) { index, block in
                ContentBlockView(block: block)
            }
        }
    }
}

struct ContentBlockView: View {
    let block: ContentBlock
    
    var body: some View {
        switch block {
        case .text(let text):
            Text(parseMarkdown(text))
                .font(.body)
                .lineSpacing(2)
            
        case .arabicText(let arabicBlock):
            ArabicTextView(arabicBlock: arabicBlock)
            
        case .bulletPoints(let points):
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                    HStack(alignment: .top, spacing: 8) {
                        Text("•")
                            .font(.body)
                            .foregroundColor(.secondary)
                        
                        Text(parseMarkdown(point))
                            .font(.body)
                            .lineSpacing(2)
                        
                        Spacer()
                    }
                }
            }
            
        case .steps(let steps):
            VStack(alignment: .leading, spacing: 12) {
                ForEach(steps, id: \.number) { step in
                    StepView(step: step)
                }
            }
            
        case .quote(let quote, let source):
            QuoteView(quote: quote, source: source)
        }
    }
    
    private func parseMarkdown(_ text: String) -> AttributedString {
        do {
            return try AttributedString(markdown: text)
        } catch {
            return AttributedString(text)
        }
    }
}

struct ArabicTextView: View {
    let arabicBlock: ArabicTextBlock
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Arabic text
            Text(arabicBlock.arabic)
                .font(.title3)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
                .environment(\.layoutDirection, .rightToLeft)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(ThemeColors.cardBackground)
                )
            
            // Transliteration
            if let transliteration = arabicBlock.transliteration {
                Text(transliteration)
                    .font(.subheadline)
                    .italic()
                    .foregroundColor(ThemeColors.secondaryText)
            }
            
            // Translation
            Text(arabicBlock.translation)
                .font(.subheadline)
                .foregroundColor(ThemeColors.primaryText)
        }
    }
}

struct StepView: View {
    let step: StepBlock
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Step number
            Text("\(step.number)")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(width: 28, height: 28)
                .background(Circle().fill(.blue))
            
            VStack(alignment: .leading, spacing: 6) {
                Text(step.title)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text(step.description)
                    .font(.body)
                    .foregroundColor(ThemeColors.secondaryText)
                
                if let arabicText = step.arabicText {
                    ArabicTextView(arabicBlock: arabicText)
                        .padding(.top, 4)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(ThemeColors.primaryBackground)
                .shadow(color: .black.opacity(0.05), radius: 1, x: 0, y: 1)
        )
    }
}

struct QuoteView: View {
    let quote: String
    let source: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(quote)
                .font(.body)
                .italic()
                .foregroundColor(ThemeColors.primaryText)
            
            if !source.isEmpty {
                Text("— \(source)")
                    .font(.caption)
                    .foregroundColor(ThemeColors.secondaryText)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.blue.opacity(0.05))
                )
        )
    }
}

#Preview {
    IslamicGuideView()
}