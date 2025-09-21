//
//  HadithReaderView.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/25/25.
//

import SwiftUI

struct HadithReaderView: View {
    @StateObject private var viewModel = HadithViewModel()
    @State private var selectedCollection: HadithCollection?
    @State private var searchText = ""
    @State private var showSearch = false
    @State private var fontSize: CGFloat = 16
    @State private var showArabic = true
    @State private var showTranslation = true
    @State private var expandedHadithId: String? = nil
    @State private var hadithOfTheDay: Hadith? = nil

    
    var body: some View {
        VStack(spacing: 0) {
                // Search Bar - Always at top
                searchBar
                
                // Collection Selector
                if viewModel.searchResults.isEmpty && !showSearch {
                    collectionSelector
                }
                
                // Content
                if viewModel.isLoading {
                    loadingView
                } else if !viewModel.searchResults.isEmpty {
                    searchResultsView
                } else if let hadith = viewModel.currentHadith {
                    hadithContentView(hadith)
                } else {
                    hadithOfTheDayView
                }
            }
            .background(
                ThemeColors.adaptiveGradient
                    .ignoresSafeArea()
            )
            .navigationTitle("📜 Hadith Reader")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.clear, for: .navigationBar)
        .onAppear {
            viewModel.loadCollections()
            loadHadithOfTheDay()
        }
        .onSubmit(of: .search) {
            performSearch()
        }
        .onChange(of: searchText) {
            if searchText.isEmpty {
                viewModel.clearSearch()
                showSearch = false
            } else {
                showSearch = true
            }
        }
        .fullScreenCover(item: Binding<ExpandedHadith?>(
            get: { 
                if let expandedId = expandedHadithId {
                    if let hadith = viewModel.currentHadith, hadith.id == expandedId {
                        return ExpandedHadith(hadith: hadith)
                    }
                    if let hadith = hadithOfTheDay, hadith.id == expandedId {
                        return ExpandedHadith(hadith: hadith)
                    }
                }
                return nil
            },
            set: { _ in expandedHadithId = nil }
        )) { expandedHadith in
            expandedHadithView(expandedHadith.hadith)
        }
    }
    
    private var searchBar: some View {
        VStack(spacing: 12) {
            HStack {
                TextField("Search by keyword, narrator, book...", text: $searchText)
                    .textFieldStyle(PlainTextFieldStyle())
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.done)
                    .onSubmit {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                    .onTapGesture {
                        showSearch = true
                    }
                
                if !searchText.isEmpty {
                    Button(action: {
                        searchText = ""
                        viewModel.clearSearch()
                        showSearch = false
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                    }
                } else {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(ThemeColors.cardBackground)
            .cornerRadius(10)
            
            // Show search button only when typing and no results
            if showSearch && !searchText.isEmpty && viewModel.searchResults.isEmpty {
                Button("Search All Collections") {
                    performSearch()
                }
                .buttonStyle(SearchButtonStyle(isPrimary: true))
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
    
    private func performSearch() {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        viewModel.searchHadiths(query: query, collection: nil) // Always search all collections
        
        // Dismiss keyboard
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    private var collectionSelector: some View {
        VStack(spacing: 12) {
            collectionScrollView
        }
        .padding(.vertical, 16)
        .background(collectionSelectorBackground)
        .padding(.horizontal, 16)
    }
    
    private var collectionScrollView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(viewModel.collections) { collection in
                    collectionButton(collection)
                }
            }
            .padding(.horizontal, 20)
        }
    }
    
    private func collectionButton(_ collection: HadithCollection) -> some View {
        Button(action: {
            selectedCollection = collection
            viewModel.selectCollection(collection)
        }) {
            collectionButtonContent(collection)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func collectionButtonContent(_ collection: HadithCollection) -> some View {
        VStack(spacing: 8) {
            Text(collection.name)
                .font(.headline)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
            
            Text(collection.arabicName)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Text("\(collection.totalHadiths) hadiths")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(16)
        .frame(width: 160)
        .background(collectionButtonBackground(collection))
        .foregroundColor(selectedCollection?.id == collection.id ? .blue : .primary)
        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
    }
    
    private func collectionButtonBackground(_ collection: HadithCollection) -> some View {
        Group {
            if selectedCollection?.id == collection.id {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.blue.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.blue, lineWidth: 2)
                    )
            } else {
                RoundedRectangle(cornerRadius: 16)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(.white.opacity(0.2), lineWidth: 2)
                    )
            }
        }
    }
    
    private var collectionSelectorBackground: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(.ultraThinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(.white.opacity(0.2), lineWidth: 1)
            )
    }
    
    private var loadingView: some View {
        VStack {
            ProgressView()
                .scaleEffect(1.5)
            Text("Loading hadith...")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var searchResultsView: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Search Results")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(viewModel.searchResults.count) found")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Button("Clear") {
                    viewModel.clearSearch()
                    searchText = ""
                }
                .font(.subheadline)
                .foregroundColor(.blue)
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(Color(.systemGray6))
            
            if viewModel.searchResults.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                    
                    Text("No hadiths found")
                        .font(.headline)
                        .foregroundColor(ThemeColors.secondaryText)
                    
                    Text("Try searching with different keywords")
                        .font(.subheadline)
                        .foregroundColor(ThemeColors.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
            } else {
                List(viewModel.searchResults) { hadith in
                    HadithSearchResultCard(hadith: hadith, searchQuery: searchText) {
                        viewModel.selectHadith(hadith)
                        viewModel.clearSearch()
                        searchText = ""
                        showSearch = false
                    }
                }
                .listStyle(PlainListStyle())
            }
        }
    }
    
    private func hadithContentView(_ hadith: Hadith) -> some View {
        ScrollView {
            hadithCard(hadith)
                .padding(.horizontal, 16)
                .padding(.vertical, 20)
        }
    }
    
    private func hadithCard(_ hadith: Hadith) -> some View {
        HStack(spacing: 0) {
            decorativeBorder
            hadithMainContent(hadith)
            decorativeBorder
        }
        .background(hadithCardBackground)
    }
    
    private var decorativeBorder: some View {
        VStack(spacing: 8) {
            ForEach(0..<15, id: \.self) { _ in
                Circle()
                    .fill(Color(red: 0.8, green: 0.6, blue: 0.2))
                    .frame(width: 8, height: 8)
            }
            Spacer()
        }
        .frame(width: 30)
        .padding(.vertical, 20)
    }
    
    private func hadithMainContent(_ hadith: Hadith) -> some View {
        VStack(spacing: 24) {
            HStack {
                Button(action: {
                    expandedHadithId = expandedHadithId == hadith.id ? nil : hadith.id
                }) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.title3)
                        .foregroundColor(.green)
                }
                Spacer()
            }
            
            decorativeLine
            hadithHeader(hadith)
            
            if showArabic && !hadith.arabicText.isEmpty {
                arabicTextView(hadith.arabicText)
            }
            
            if showTranslation {
                translationView(hadith.translation)
            }
            
            hadithDetails(hadith)
            decorativeLine
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 20)
        .onTapGesture(count: 2) {
            expandedHadithId = hadith.id
        }
    }
    
    private var decorativeLine: some View {
        HStack(spacing: 4) {
            ForEach(0..<10, id: \.self) { _ in
                Circle()
                    .fill(Color(red: 0.8, green: 0.6, blue: 0.2))
                    .frame(width: 6, height: 6)
            }
        }
    }
    
    private var hadithCardBackground: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Color.white)
            .stroke(Color(red: 0.8, green: 0.6, blue: 0.2), lineWidth: 2)
            .shadow(color: Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.3), radius: 8, x: 0, y: 4)
    }
    
    private func hadithHeader(_ hadith: Hadith) -> some View {
        VStack(spacing: 12) {
            Text(hadith.collection)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
            
            if !hadith.book.isEmpty {
                Text(hadith.book)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.primary)
            }
            
            if !hadith.chapter.isEmpty {
                Text(hadith.chapter)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            Text("Hadith \(hadith.hadithNumber)")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(red: 0.8, green: 0.6, blue: 0.2), lineWidth: 2)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.05))
                )
        )
    }
    
    private func arabicTextView(_ text: String) -> some View {
        Text(text)
            .font(.custom("KFGQPC Uthmanic Script HAFS", size: fontSize + 4))
            .multilineTextAlignment(.trailing)
            .lineSpacing(16)
            .environment(\.layoutDirection, .rightToLeft)
            .foregroundColor(Color(red: 0.2, green: 0.15, blue: 0.1))
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.05))
            )
    }
    
    private func translationView(_ text: String) -> some View {
        Text(text)
            .font(.system(size: fontSize, design: .serif))
            .multilineTextAlignment(.leading)
            .lineSpacing(8)
            .foregroundColor(Color(red: 0.4, green: 0.35, blue: 0.3))
            .italic()
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.blue.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                    )
            )
    }
    
    private func hadithDetails(_ hadith: Hadith) -> some View {
        VStack(spacing: 16) {
            if !hadith.narrator.isEmpty {
                HStack {
                    Image(systemName: "person.circle")
                        .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                    Text("Narrator")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                    
                    Spacer()
                    
                    Text(hadith.narrator)
                        .font(.subheadline)
                        .multilineTextAlignment(.trailing)
                }
            }
            
            if !hadith.grade.isEmpty {
                HStack {
                    Image(systemName: "checkmark.seal")
                        .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                    Text("Grade")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                    
                    Spacer()
                    
                    AuthenticityBadge(grade: hadith.grade)
                }
            }
            
            if !hadith.reference.isEmpty {
                HStack {
                    Image(systemName: "book")
                        .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                    Text("Reference")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                    
                    Spacer()
                    
                    Text(hadith.reference)
                        .font(.subheadline)
                        .multilineTextAlignment(.trailing)
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.3), lineWidth: 1)
                )
        )
    }
    
    private var hadithOfTheDayView: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 16) {
                    Image(systemName: "text.book.closed")
                        .font(.system(size: 40))
                        .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                    
                    Text("Select a Collection")
                        .font(.title2)
                        .fontWeight(.medium)
                    
                    Text("Choose a hadith collection to start reading")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)
                
                if let hadith = hadithOfTheDay {
                    VStack(spacing: 16) {
                        HStack {
                            Image(systemName: "sun.max")
                                .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                            Text("Hadith of the Day")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                            Spacer()
                        }
                        
                        hadithCard(hadith)
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }
    
    private func loadHadithOfTheDay() {
        viewModel.getRandomDailyHadith { hadith in
            DispatchQueue.main.async {
                hadithOfTheDay = hadith
            }
        }
    }
    
    private func expandedHadithView(_ hadith: Hadith) -> some View {
        ZStack {
            Color.white.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 20) {
                    HStack {
                        Button(action: {
                            expandedHadithId = nil
                        }) {
                            Image(systemName: "arrow.down.right.and.arrow.up.left")
                                .font(.title2)
                                .foregroundColor(.blue)
                        }
                        
                        Spacer()
                        
                        Text(hadith.collection)
                            .font(.headline)
                    }
                    .padding()
                    
                    VStack(spacing: 30) {
                        Text(hadith.collection)
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                        
                        if !hadith.arabicText.isEmpty {
                            Text(hadith.arabicText)
                                .font(.custom("KFGQPC Uthmanic Script HAFS", size: fontSize + 16))
                                .multilineTextAlignment(.trailing)
                                .lineSpacing(16)
                                .environment(\.layoutDirection, .rightToLeft)
                                .foregroundColor(Color(red: 0.2, green: 0.15, blue: 0.1))
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .padding(.horizontal)
                        }
                        
                        Text(hadith.translation)
                            .font(.system(size: fontSize + 6, design: .serif))
                            .foregroundColor(Color(red: 0.4, green: 0.35, blue: 0.3))
                            .multilineTextAlignment(.leading)
                            .lineSpacing(8)
                            .italic()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal)
                    }
                    .padding()
                }
            }
            .onTapGesture(count: 2) {
                expandedHadithId = nil
            }
            .gesture(
                DragGesture()
                    .onEnded { value in
                        if abs(value.translation.width) > 100 {
                            // Swipe left or right - load random hadith
                            if let collection = selectedCollection {
                                viewModel.loadRandomHadith(from: collection)
                            }
                        }
                    }
            )
        }
    }
    

    

}

struct ExpandedHadith: Identifiable {
    let id = UUID()
    let hadith: Hadith
}

struct HadithSearchResultCard: View {
    let hadith: Hadith
    let searchQuery: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(hadith.collection)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.blue)
                        
                        if !hadith.book.isEmpty {
                            Text(hadith.book)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(hadith.reference)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        if !hadith.grade.isEmpty {
                            AuthenticityBadge(grade: hadith.grade)
                        }
                    }
                }
                
                Text(hadith.translation)
                    .font(.subheadline)
                    .lineLimit(4)
                    .multilineTextAlignment(.leading)
                
                if !hadith.narrator.isEmpty {
                    HStack {
                        Image(systemName: "person.circle")
                            .foregroundColor(.blue)
                            .font(.caption)
                        
                        Text(hadith.narrator)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.horizontal)
        .padding(.vertical, 4)
    }
}

struct DetailRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.blue)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .multilineTextAlignment(.trailing)
        }
    }
}

struct AuthenticityBadge: View {
    let grade: String
    
    private var gradeInfo: (color: Color, text: String) {
        let lowercased = grade.lowercased()
        if lowercased.contains("sahih") {
            return (.green, "Sahih")
        } else if lowercased.contains("hasan") {
            return (.orange, "Hasan")
        } else if lowercased.contains("daif") || lowercased.contains("weak") {
            return (.red, "Da'if")
        } else {
            return (.gray, grade)
        }
    }
    
    var body: some View {
        Text(gradeInfo.text)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(gradeInfo.color)
            .cornerRadius(6)
    }
}

struct SearchButtonStyle: ButtonStyle {
    let isPrimary: Bool
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline)
            .fontWeight(.medium)
            .foregroundColor(isPrimary ? .white : .blue)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                isPrimary ? Color.blue : Color.blue.opacity(0.1)
            )
            .cornerRadius(8)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}



#Preview {
    HadithReaderView()
}
