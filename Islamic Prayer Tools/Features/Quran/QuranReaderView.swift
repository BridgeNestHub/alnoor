import SwiftUI
import AVFoundation

// Fixed version with proper verse number alignment inside the decorative symbol

struct QuranReaderView: View {
    @StateObject private var viewModel = QuranViewModel()
    @StateObject private var seamlessPlayer = SeamlessAudioPlayer()
    @StateObject private var preferencesManager = UserPreferencesManager.shared
    @State private var selectedSurah: Surah?
    @State private var showSettings = false
    @State private var expandedAyahIndex: Int? = nil
    @State private var showTranslationSelection = false
    
    // Computed properties from preferences manager
    private var selectedReciter: Reciter? {
        get { preferencesManager.selectedReciter }
        set { preferencesManager.selectedReciter = newValue }
    }
    
    private var fontSize: CGFloat {
        get { preferencesManager.fontSize }
        set { preferencesManager.fontSize = newValue }
    }
    
    private var isDarkMode: Bool {
        get { preferencesManager.isDarkMode }
        set { preferencesManager.isDarkMode = newValue }
    }
    
    private var showTranslation: Bool {
        get { preferencesManager.showTranslation }
        set { preferencesManager.showTranslation = newValue }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                controlsHeader
                
                if viewModel.isLoading {
                    VStack {
                        Spacer()
                        ProgressView("Loading Quran...")
                            .progressViewStyle(CircularProgressViewStyle())
                            .scaleEffect(1.2)
                        Spacer()
                    }
                } else if let error = viewModel.errorMessage {
                    VStack {
                        Spacer()
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(.orange)
                        Text("Error Loading Quran")
                            .font(.headline)
                            .padding(.top)
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding()
                        Button("Retry") {
                            if let surah = selectedSurah {
                                viewModel.loadAyahs(for: surah)
                            } else {
                                viewModel.loadSurahs()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        Spacer()
                    }
                } else if let surah = selectedSurah {
                    quranContentView(surah)
                } else {
                    surahSelectionView
                }
            }
            .background(
                ThemeColors.adaptiveGradient
                    .ignoresSafeArea()
            )
            .navigationTitle("📖 Quran Reader")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.clear, for: .navigationBar)
            .navigationBarBackButtonHidden(selectedSurah != nil)
            .toolbar {
                if selectedSurah != nil {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(action: {
                            selectedSurah = nil
                        }) {
                            HStack {
                                Image(systemName: "chevron.left")
                                Text("Surahs")
                            }
                        }
                    }
                }
            }
        }
        .onAppear {
            if preferencesManager.selectedReciter == nil && !viewModel.reciters.isEmpty {
                preferencesManager.selectedReciter = viewModel.reciters.first
            }
        }
        .onDisappear {
            seamlessPlayer.stop()
            viewModel.stopAudio()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("UpdateSelectedSurah"))) { notification in
            if let surah = notification.object as? Surah {
                selectedSurah = surah
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("LoadNextSurah"))) { notification in
            if let nextSurahNumber = notification.object as? Int,
               let nextSurah = viewModel.surahs.first(where: { $0.number == nextSurahNumber }) {
                selectedSurah = nextSurah
                viewModel.loadAyahs(for: nextSurah)
                
                // Continue playback once ayahs are loaded
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    seamlessPlayer.continueWithNextSurah(surah: nextSurah, ayahs: viewModel.ayahs)
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            settingsView
        }
        .sheet(isPresented: $showTranslationSelection) {
            TranslationSelectionView(viewModel: viewModel)
        }
        .fullScreenCover(item: Binding<ExpandedAyah?>(
            get: { 
                if expandedAyahIndex != nil,
                   let surah = selectedSurah {
                    return ExpandedAyah(ayah: Ayah(number: 1, arabicText: "", translation: ""), surah: surah, isContinuous: true)
                }
                return nil
            },
            set: { _ in expandedAyahIndex = nil }
        )) { expandedAyah in
            expandedAyahView(expandedAyah.ayah, surah: expandedAyah.surah, isContinuous: true)
        }
    }
    
    private var controlsHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Picker("List Mode", selection: $viewModel.listMode) {
                    ForEach(QuranViewModel.ListMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .frame(width: 120)
                
                Spacer()
                
                if selectedSurah != nil {
                    Picker("Display Mode", selection: $viewModel.displayMode) {
                        ForEach(QuranViewModel.DisplayMode.allCases, id: \.self) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .frame(width: 200)
                    .disabled(showTranslation)
                }
            }
            
            HStack {
                if viewModel.listMode == .surah {
                    Menu {
                        ForEach(viewModel.surahs) { surah in
                            Button("\(surah.number). \(surah.englishName)") {
                                selectSurah(surah)
                            }
                        }
                    } label: {
                        HStack {
                            Text(selectedSurah?.englishName ?? "Select Surah")
                                .font(.headline)
                            Spacer()
                            Image(systemName: "chevron.down")
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                    .frame(maxWidth: 200)
                } else {
                    Menu {
                        ForEach(viewModel.juzzes) { juzz in
                            Button("\(juzz.number). \(juzz.name)") {
                                if let surah = viewModel.surahs.first(where: { $0.number == juzz.startSurah }) {
                                    selectSurah(surah)
                                }
                            }
                        }
                    } label: {
                        HStack {
                            Text("Select Juzz")
                                .font(.headline)
                            Spacer()
                            Image(systemName: "chevron.down")
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                    .frame(maxWidth: 200)
                }
                
                Spacer()
                
                HStack(spacing: 12) {
                    Button(action: {
                        showTranslationSelection = true
                    }) {
                        HStack {
                            Image(systemName: "globe")
                            Text("\(viewModel.selectedTranslations.count)")
                                .font(.caption)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.1))
                        .foregroundColor(.blue)
                        .cornerRadius(6)
                    }
                    
                    Button(action: {
                        showSettings = true
                    }) {
                        Image(systemName: "gear")
                            .font(.title2)
                    }
                }
            }
            
            if selectedSurah != nil {
                audioControlsView
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    private var audioControlsView: some View {
        HStack {
            Menu {
                ForEach(viewModel.reciters) { reciter in
                    Button(reciter.name) {
                        preferencesManager.selectedReciter = reciter
                    }
                }
            } label: {
                HStack {
                    Image(systemName: "person.wave.2")
                    Text(preferencesManager.selectedReciter?.name ?? "Select Reciter")
                        .font(.caption)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color(.systemGray6))
                .cornerRadius(6)
            }
            
            Spacer()
            
            HStack(spacing: 12) {
                Button(action: {
                    if seamlessPlayer.isPlaying {
                        seamlessPlayer.pause()
                        viewModel.stopAudio() // Stop any other audio
                    } else if let surah = selectedSurah, let reciter = preferencesManager.selectedReciter {
                        viewModel.stopAudio() // Stop any existing audio
                        seamlessPlayer.startPlayback(surah: surah, startingAyah: 1, reciter: reciter, ayahs: viewModel.ayahs)
                    }
                }) {
                    Image(systemName: seamlessPlayer.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                .disabled(preferencesManager.selectedReciter == nil)
                
                Menu {
                    Button("1x") { viewModel.setPlaybackSpeed(1.0) }
                    Button("1.5x") { viewModel.setPlaybackSpeed(1.5) }
                    Button("2x") { viewModel.setPlaybackSpeed(2.0) }
                } label: {
                    Text("\(viewModel.playbackSpeed, specifier: "%.1f")x")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(.systemGray6))
                        .cornerRadius(4)
                }
            }
        }
    }
    
    private func quranContentView(_ surah: Surah) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                ZStack {
                HStack(spacing: 0) {
                    VStack(spacing: 8) {
                        ForEach(0..<30, id: \.self) { i in
                            if i % 3 == 0 {
                                Star8()
                                    .fill(Color(red: 0.8, green: 0.6, blue: 0.2))
                                    .frame(width: 12, height: 12)
                            } else {
                                Circle()
                                    .fill(Color(red: 0.8, green: 0.6, blue: 0.2))
                                    .frame(width: 6, height: 6)
                            }
                        }
                        Spacer()
                    }
                    .frame(width: 30)
                    .padding(.vertical, 20)
                    
                    VStack(spacing: 20) {
                        HStack(spacing: 4) {
                            ForEach(0..<20, id: \.self) { i in
                                if i % 4 == 0 {
                                    Star8()
                                        .fill(Color(red: 0.8, green: 0.6, blue: 0.2))
                                        .frame(width: 8, height: 8)
                                } else {
                                    Circle()
                                        .fill(Color(red: 0.8, green: 0.6, blue: 0.2))
                                        .frame(width: 4, height: 4)
                                }
                            }
                        }
                        
                        VStack(spacing: 12) {
                            Text(surah.arabicName)
                                .font(.custom("KFGQPC Uthmanic Script HAFS", size: fontSize + 6))
                                .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                            
                            Text(surah.englishName)
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(isDarkMode ? .white : .black)
                            
                            Text("\(surah.totalAyahs) Verses")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color(red: 0.8, green: 0.6, blue: 0.2), lineWidth: 2)
                        )
                        
                        bismillahView(for: surah)

                        if showTranslation || viewModel.displayMode == .verseByVerse {
                            if showTranslation || viewModel.displayMode == .verseByVerse {
                            verseByVerseView(surah)
                        } else {
                            continuousAyahsView(surah)
                        }
                        } else {
                            continuousAyahsView(surah)
                        }
                        
                        HStack(spacing: 4) {
                            ForEach(0..<20, id: \.self) { i in
                                if i % 4 == 0 {
                                    Star8()
                                        .fill(Color(red: 0.8, green: 0.6, blue: 0.2))
                                        .frame(width: 8, height: 8)
                                } else {
                                    Circle()
                                        .fill(Color(red: 0.8, green: 0.6, blue: 0.2))
                                        .frame(width: 4, height: 4)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 20)
                    
                    VStack(spacing: 8) {
                        ForEach(0..<30, id: \.self) { i in
                            if i % 3 == 0 {
                                Star8()
                                    .fill(Color(red: 0.8, green: 0.6, blue: 0.2))
                                    .frame(width: 12, height: 12)
                            } else {
                                Circle()
                                    .fill(Color(red: 0.8, green: 0.6, blue: 0.2))
                                    .frame(width: 6, height: 6)
                            }
                        }
                        Spacer()
                    }
                    .frame(width: 30)
                    .padding(.vertical, 20)
                }
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(isDarkMode ? Color(red: 0.08, green: 0.08, blue: 0.12) : Color.white)
                        .stroke(Color(red: 0.8, green: 0.6, blue: 0.2), lineWidth: 2)
                        .shadow(color: Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.3), radius: 8, x: 0, y: 4)
                    )
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 20)
            }
            .onChange(of: seamlessPlayer.currentAyahIndex) { oldIndex, newIndex in
                withAnimation(.easeInOut(duration: 0.5)) {
                    proxy.scrollTo("ayah_\(newIndex)", anchor: .center)
                }
            }
        }
    }
    
    private var surahSelectionView: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                if viewModel.listMode == .surah {
                    ForEach(viewModel.surahs) { surah in
                        Button(action: { selectSurah(surah) }) {
                            VStack(spacing: 8) {
                                Text("\(surah.number)")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.blue)
                                
                                Text(surah.englishName)
                                    .font(.headline)
                                    .multilineTextAlignment(.center)
                                
                                Text(surah.arabicName)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                Text("\(surah.totalAyahs) Ayahs")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(20)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(.ultraThinMaterial)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(.white.opacity(0.2), lineWidth: 1)
                                    )
                            )
                            .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                } else {
                    ForEach(viewModel.juzzes) { juzz in
                        Button(action: {
                            if let surah = viewModel.surahs.first(where: { $0.number == juzz.startSurah }) {
                                selectSurah(surah)
                            }
                        }) {
                            VStack(spacing: 8) {
                                Text("\(juzz.number)")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.green)
                                
                                Text(juzz.name)
                                    .font(.headline)
                                    .multilineTextAlignment(.center)
                                
                                Text("Surah \(juzz.startSurah) - \(juzz.endSurah)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(20)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(.ultraThinMaterial)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(.white.opacity(0.2), lineWidth: 1)
                                    )
                            )
                            .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            .padding()
        }
    }
    
    private var settingsView: some View {
        NavigationView {
            Form {
                Section("Display") {
                    HStack {
                        Text("Font Size")
                        Spacer()
                        Slider(value: $preferencesManager.fontSize, in: 18...36, step: 1)
                            .frame(width: 120)
                        Text("\(Int(preferencesManager.fontSize))")
                            .frame(width: 30)
                    }
                    
                    Toggle("Night Mode", isOn: $preferencesManager.isDarkMode)
                    
                    Toggle("Show Translation", isOn: $preferencesManager.showTranslation)
                        .onChange(of: preferencesManager.showTranslation) { oldValue, newValue in
                            if newValue {
                                preferencesManager.displayMode = .verseByVerse
                            }
                        }
                    
                    Picker("Display Mode", selection: $preferencesManager.displayMode) {
                        ForEach(QuranViewModel.DisplayMode.allCases, id: \.self) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .disabled(preferencesManager.showTranslation)
                    
                    if preferencesManager.showTranslation {
                        Text("Translation mode uses verse-by-verse display")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Section("Translations") {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Selected Translations")
                            Text("\(viewModel.selectedTranslations.count) active")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button("Manage") {
                            showTranslationSelection = true
                        }
                        .foregroundColor(.blue)
                    }
                    
                    if !viewModel.selectedTranslations.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(viewModel.selectedTranslations.prefix(3)) { translation in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(translation.name)
                                            .font(.subheadline)
                                        Text(translation.languageName)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    if translation.id == viewModel.primaryTranslation.id {
                                        Image(systemName: "star.fill")
                                            .foregroundColor(.yellow)
                                            .font(.caption)
                                    }
                                }
                            }
                            
                            if viewModel.selectedTranslations.count > 3 {
                                Text("and \(viewModel.selectedTranslations.count - 3) more...")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                
                Section("Audio") {
                    Toggle("Auto-play Next Ayah", isOn: $preferencesManager.autoPlayEnabled)
                    
                    Picker("Reciter", selection: $preferencesManager.selectedReciter) {
                        Text("Select Reciter").tag(nil as Reciter?)
                        ForEach(viewModel.reciters) { reciter in
                            VStack(alignment: .leading) {
                                Text(reciter.name)
                                Text(reciter.arabicName)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .tag(reciter as Reciter?)
                        }
                    }
                    
                    HStack {
                        Text("Playback Speed")
                        Spacer()
                        Menu {
                            Button("1x") { 
                                preferencesManager.playbackSpeed = 1.0
                                viewModel.setPlaybackSpeed(1.0) 
                            }
                            Button("1.5x") { 
                                preferencesManager.playbackSpeed = 1.5
                                viewModel.setPlaybackSpeed(1.5) 
                            }
                            Button("2x") { 
                                preferencesManager.playbackSpeed = 2.0
                                viewModel.setPlaybackSpeed(2.0) 
                            }
                        } label: {
                            Text("\(preferencesManager.playbackSpeed, specifier: "%.1f")x")
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        showSettings = false
                    }
                }
            }
            .sheet(isPresented: $showTranslationSelection) {
                TranslationSelectionView(viewModel: viewModel)
            }
        }
    }
    
    private func selectSurah(_ surah: Surah) {
        selectedSurah = surah
        viewModel.loadAyahs(for: surah)
    }

    private func bismillahView(for surah: Surah) -> some View {
        if surah.number == 9 {
            return EmptyView().eraseToAnyView()
        }
        
        let bismillahAyah = viewModel.ayahs.first { $0.arabicText.contains("بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ") }

        if let bismillah = bismillahAyah {
            if surah.number == 1 {
                return EmptyView().eraseToAnyView()
            }

            return Text(bismillah.arabicText)
                .font(.custom("KFGQPC Uthmanic Script HAFS", size: fontSize + 2))
                .multilineTextAlignment(.center)
                .foregroundColor(isDarkMode ? Color(red: 0.9, green: 0.85, blue: 0.7) : Color(red: 0.2, green: 0.15, blue: 0.1))
                .eraseToAnyView()
        }
        
        return EmptyView().eraseToAnyView()
    }

    private func continuousAyahsView(_ surah: Surah) -> some View {
        VStack(spacing: 20) {
            HStack {
                Button(action: {
                    expandedAyahIndex = 0
                }) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.title3)
                        .foregroundColor(.green)
                }
                Spacer()
            }
            
            let displayAyahs = viewModel.ayahs
            
            VStack(spacing: 8) {
                ForEach(Array(displayAyahs.enumerated()), id: \.offset) { index, ayah in
                    VStack {
                        EmptyView().id("ayah_\(index)")
                        Text("\(ayah.arabicText) " + verseNumberSymbolText(ayah.number))
                    }
                        .font(.custom("KFGQPC Uthmanic Script HAFS", size: fontSize))
                        .multilineTextAlignment(.trailing)
                        .lineSpacing(16)
                        .foregroundColor(isDarkMode ? Color(red: 0.9, green: 0.85, blue: 0.7) : Color(red: 0.2, green: 0.15, blue: 0.1))
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(seamlessPlayer.currentAyahIndex == index ? Color.blue.opacity(0.3) : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(seamlessPlayer.currentAyahIndex == index ? Color.blue : Color.clear, lineWidth: 2)
                        )
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.05))
        )
        .onTapGesture(count: 2) {
            expandedAyahIndex = 0
        }
    }

    private func verseByVerseView(_ surah: Surah) -> some View {
        VStack(spacing: 16) {
            let filteredAyahs = viewModel.ayahs
            
            ForEach(Array(filteredAyahs.enumerated()), id: \.offset) { index, ayah in
                VStack(spacing: 12) {
                    EmptyView().id("ayah_\(index)")
                    VStack(alignment: .trailing, spacing: 8) {
                        HStack(alignment: .top, spacing: 8) {
                            Button(action: {
                                if let reciter = preferencesManager.selectedReciter {
                                    if seamlessPlayer.isPlaying && seamlessPlayer.currentAyahIndex == index {
                                        seamlessPlayer.pause()
                                        viewModel.stopAudio()
                                    } else {
                                        viewModel.stopAudio() // Stop any existing audio
                                        seamlessPlayer.startPlayback(surah: surah, startingAyah: ayah.number, reciter: reciter, ayahs: viewModel.ayahs)
                                    }
                                }
                            }) {
                                Image(systemName: seamlessPlayer.isPlaying && seamlessPlayer.currentAyahIndex == index ? "pause.circle.fill" : "play.circle")
                                    .foregroundColor(.blue)
                            }
                            .disabled(preferencesManager.selectedReciter == nil)
                            
                            Button(action: {
                                expandedAyahIndex = index
                            }) {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.title3)
                                    .foregroundColor(.green)
                            }
                            
                            verseNumberSymbol(ayah.number)
                            
                            Text(ayah.arabicText)
                                .font(.custom("KFGQPC Uthmanic Script HAFS", size: fontSize))
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .lineSpacing(12)
                                .foregroundColor(isDarkMode ? Color(red: 0.9, green: 0.85, blue: 0.7) : Color(red: 0.2, green: 0.15, blue: 0.1))
                        }
                        
                        if showTranslation {
                            VStack(alignment: .leading, spacing: 12) {
                                // Primary translation first
                                let primaryText = ayah.getTranslation(for: viewModel.primaryTranslation.id)
                                if !primaryText.isEmpty {
                                    VStack(alignment: .leading, spacing: 6) {
                                        if viewModel.selectedTranslations.count > 1 {
                                            HStack {
                                                Text(viewModel.primaryTranslation.name)
                                                    .font(.caption)
                                                    .fontWeight(.semibold)
                                                    .foregroundColor(.blue)
                                                Image(systemName: "star.fill")
                                                    .font(.caption2)
                                                    .foregroundColor(.yellow)
                                                Spacer()
                                            }
                                        }
                                        
                                        Text(primaryText)
                                            .font(.system(size: fontSize - 3, design: .serif))
                                            .foregroundColor(isDarkMode ? Color(red: 0.8, green: 0.75, blue: 0.6) : Color(red: 0.2, green: 0.15, blue: 0.1))
                                            .multilineTextAlignment(.leading)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .lineSpacing(8)
                                            .fontWeight(.medium)
                                    }
                                    .padding(.bottom, 8)
                                }
                                
                                // Other translations
                                ForEach(viewModel.selectedTranslations.filter { $0.id != viewModel.primaryTranslation.id }) { translation in
                                    let translationText = ayah.getTranslation(for: translation.id)
                                    if !translationText.isEmpty {
                                        VStack(alignment: .leading, spacing: 4) {
                                            HStack {
                                                Text(translation.name)
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                Text("•")
                                                    .font(.caption2)
                                                    .foregroundColor(.secondary)
                                                Text(translation.languageName)
                                                    .font(.caption2)
                                                    .foregroundColor(.secondary)
                                                Spacer()
                                            }
                                            
                                            Text(translationText)
                                                .font(.system(size: fontSize - 5, design: .serif))
                                                .foregroundColor(isDarkMode ? Color(red: 0.6, green: 0.55, blue: 0.4) : Color(red: 0.5, green: 0.45, blue: 0.4))
                                                .multilineTextAlignment(.leading)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                                .lineSpacing(6)
                                                .italic()
                                        }
                                        .padding(.bottom, 6)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(seamlessPlayer.currentAyahIndex == index ? Color.blue.opacity(0.3) : Color(red: 0.8, green: 0.6, blue: 0.2).opacity(0.05))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(seamlessPlayer.currentAyahIndex == index ? Color.blue : Color.clear, lineWidth: 3)
                )
                .onAppear {
                    print("Ayah \(index) rendered. Current playing: \(seamlessPlayer.currentAyahIndex), isPlaying: \(seamlessPlayer.isPlaying)")
                }
                .animation(.easeInOut(duration: 0.3), value: seamlessPlayer.currentAyahIndex)
                .onTapGesture(count: 2) {
                    expandedAyahIndex = index
                }
            }
        }
    }
    
    private func convertToArabicNumber(_ number: Int) -> String {
        let numberString = String(number)
        var result = ""
        for char in numberString {
            switch char {
            case "0": result += "٠"
            case "1": result += "١"
            case "2": result += "٢"
            case "3": result += "٣"
            case "4": result += "٤"
            case "5": result += "٥"
            case "6": result += "٦"
            case "7": result += "٧"
            case "8": result += "٨"
            case "9": result += "٩"
            default: result += String(char)
            }
        }
        return result
    }

    // FIXED: Custom circular symbol with number properly centered inside
    private func verseNumberSymbol(_ number: Int) -> some View {
        ZStack {
            Circle()
                .stroke(Color(red: 0.8, green: 0.6, blue: 0.2), lineWidth: 2)
                .frame(width: fontSize + 4, height: fontSize + 4)
            
            Text(convertToArabicNumber(number))
                .font(.system(size: fontSize - 6, weight: .medium))
                .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
        }
    }
    
    private func verseNumberSymbolText(_ number: Int) -> String {
        let arabicNumber = convertToArabicNumber(number)
        return " " + arabicNumber.map { "\($0)\u{20DD}" }.joined() + " "
    }
    
    private func expandedAyahView(_ ayah: Ayah, surah: Surah, isContinuous: Bool = false) -> some View {
        ZStack {
            (isDarkMode ? Color.black : Color.white)
                .ignoresSafeArea()
            
            ScrollView(.vertical) {
                VStack(spacing: 20) {
                    HStack {
                        Button(action: {
                            expandedAyahIndex = nil
                        }) {
                            Image(systemName: "arrow.down.right.and.arrow.up.left")
                                .font(.title2)
                                .foregroundColor(.blue)
                        }
                        
                        Spacer()
                        
                        Text(surah.englishName)
                            .font(.headline)
                    }
                    .padding()
                    
                    VStack(spacing: 30) {
                        let displayAyahs = viewModel.ayahs
                        
                        ForEach(Array(displayAyahs.enumerated()), id: \.offset) { index, ayah in
                            VStack(spacing: 15) {
                                Text(ayah.arabicText + " " + verseNumberSymbolText(ayah.number))
                                    .font(.custom("KFGQPC Uthmanic Script HAFS", size: fontSize + 16))
                                    .multilineTextAlignment(.trailing)
                                    .lineSpacing(16)
                                    .foregroundColor(isDarkMode ? Color(red: 0.9, green: 0.85, blue: 0.7) : Color(red: 0.2, green: 0.15, blue: 0.1))
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                                    .padding(.horizontal)
                                
                                if showTranslation {
                                    VStack(alignment: .leading, spacing: 16) {
                                        // Primary translation first
                                        let primaryText = ayah.getTranslation(for: viewModel.primaryTranslation.id)
                                        if !primaryText.isEmpty {
                                            VStack(alignment: .leading, spacing: 8) {
                                                if viewModel.selectedTranslations.count > 1 {
                                                    HStack {
                                                        Text(viewModel.primaryTranslation.name)
                                                            .font(.headline)
                                                            .foregroundColor(.blue)
                                                            .fontWeight(.semibold)
                                                        Image(systemName: "star.fill")
                                                            .font(.subheadline)
                                                            .foregroundColor(.yellow)
                                                        Spacer()
                                                    }
                                                }
                                                
                                                Text(primaryText)
                                                    .font(.system(size: fontSize + 8, design: .serif))
                                                    .foregroundColor(isDarkMode ? Color(red: 0.8, green: 0.75, blue: 0.6) : Color(red: 0.2, green: 0.15, blue: 0.1))
                                                    .multilineTextAlignment(.leading)
                                                    .lineSpacing(10)
                                                    .fontWeight(.medium)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                            }
                                        }
                                        
                                        // Other translations
                                        ForEach(viewModel.selectedTranslations.filter { $0.id != viewModel.primaryTranslation.id }) { translation in
                                            let translationText = ayah.getTranslation(for: translation.id)
                                            if !translationText.isEmpty {
                                                VStack(alignment: .leading, spacing: 6) {
                                                    HStack {
                                                        Text(translation.name)
                                                            .font(.subheadline)
                                                            .foregroundColor(.secondary)
                                                            .fontWeight(.medium)
                                                        Text("•")
                                                            .font(.caption)
                                                            .foregroundColor(.secondary)
                                                        Text(translation.languageName)
                                                            .font(.caption)
                                                            .foregroundColor(.secondary)
                                                        Spacer()
                                                    }
                                                    
                                                    Text(translationText)
                                                        .font(.system(size: fontSize + 4, design: .serif))
                                                        .foregroundColor(isDarkMode ? Color(red: 0.6, green: 0.55, blue: 0.4) : Color(red: 0.5, green: 0.45, blue: 0.4))
                                                        .multilineTextAlignment(.leading)
                                                        .lineSpacing(8)
                                                        .italic()
                                                        .frame(maxWidth: .infinity, alignment: .leading)
                                                }
                                                .padding(.top, 8)
                                            }
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }
                            .padding(.vertical, 10)
                        }
                    }
                    .padding()
                }
            }
            .onTapGesture(count: 2) {
                expandedAyahIndex = nil
            }
            .gesture(
                DragGesture()
                    .onEnded { value in
                        if value.translation.width > 100 {
                            // Swipe right - previous surah
                            if let currentSurah = selectedSurah,
                               let currentIndex = viewModel.surahs.firstIndex(where: { $0.number == currentSurah.number }),
                               currentIndex > 0 {
                                let previousSurah = viewModel.surahs[currentIndex - 1]
                                selectedSurah = previousSurah
                                viewModel.loadAyahs(for: previousSurah)
                            }
                        } else if value.translation.width < -100 {
                            // Swipe left - next surah
                            if let currentSurah = selectedSurah,
                               let currentIndex = viewModel.surahs.firstIndex(where: { $0.number == currentSurah.number }),
                               currentIndex < viewModel.surahs.count - 1 {
                                let nextSurah = viewModel.surahs[currentIndex + 1]
                                selectedSurah = nextSurah
                                viewModel.loadAyahs(for: nextSurah)
                            }
                        }
                    }
            )
        }
    }
}

extension View {
    func eraseToAnyView() -> AnyView {
        AnyView(self)
    }
}

struct ExpandedAyah: Identifiable {
    let id = UUID()
    let ayah: Ayah
    let surah: Surah
    let isContinuous: Bool
}

struct Star8: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        
        for i in 0..<8 {
            let angle = Double(i) * .pi / 4
            let x = center.x + cos(angle) * radius
            let y = center.y + sin(angle) * radius
            
            if i == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        path.closeSubpath()
        return path
    }
}

#Preview {
    QuranReaderView()
        .environmentObject(NotificationHandler())
}
