import AVFoundation
import Combine

class SeamlessAudioPlayer: NSObject, ObservableObject {
    @Published var isPlaying = false
    @Published var currentAyahIndex = 0
    
    private var audioPlayer: AVAudioPlayer?
    private var currentSurah: Surah?
    private var currentReciter: Reciter?
    private var ayahs: [Ayah] = []
    private var playbackTimer: Timer?
    
    override init() {
        super.init()
        setupAudioSession()
    }
    
    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.allowBluetoothA2DP])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Audio session setup failed: \(error)")
        }
    }
    
    func startPlayback(surah: Surah, startingAyah: Int, reciter: Reciter, ayahs: [Ayah]) {
        self.currentSurah = surah
        self.currentReciter = reciter
        self.ayahs = ayahs
        self.currentAyahIndex = startingAyah - 1
        
        stop()
        playAyah(ayahNumber: startingAyah)
    }
    
    func continueWithNextSurah(surah: Surah, ayahs: [Ayah]) {
        self.currentSurah = surah
        self.ayahs = ayahs
        self.currentAyahIndex = 0
        
        playAyah(ayahNumber: 1)
    }
    
    private func playAyah(ayahNumber: Int) {
        guard let surah = currentSurah, let reciter = currentReciter else { return }
        
        let audioURL = getAudioURL(surah: surah.number, ayah: ayahNumber, reciter: reciter)
        
        URLSession.shared.dataTask(with: audioURL) { [weak self] data, response, error in
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                // Try fallback URL
                let fallbackURL = self?.getFallbackURL(surah: surah.number, ayah: ayahNumber, reciter: reciter)
                if let fallbackURL = fallbackURL {
                    self?.tryPlayFromURL(fallbackURL)
                }
                return
            }
            
            guard let data = data, error == nil else { return }
            
            DispatchQueue.main.async {
                do {
                    self?.audioPlayer = try AVAudioPlayer(data: data)
                    self?.audioPlayer?.delegate = self
                    self?.audioPlayer?.play()
                    self?.isPlaying = true
                } catch {
                    print("Audio playback failed: \(error)")
                }
            }
        }.resume()
    }
    
    private func tryPlayFromURL(_ url: URL) {
        URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            guard let data = data, error == nil else { return }
            
            DispatchQueue.main.async {
                do {
                    self?.audioPlayer = try AVAudioPlayer(data: data)
                    self?.audioPlayer?.delegate = self
                    self?.audioPlayer?.play()
                    self?.isPlaying = true
                } catch {
                    print("Fallback audio playback failed: \(error)")
                }
            }
        }.resume()
    }
    
    private func getFallbackURL(surah: Int, ayah: Int, reciter: Reciter) -> URL? {
        let paddedSurah = String(format: "%03d", surah)
        let paddedAyah = String(format: "%03d", ayah)
        
        // Try different server
        return URL(string: "https://server8.mp3quran.net/afs/\(paddedSurah)\(paddedAyah).mp3")
    }
    

    

    

    

    

    
    private func loadNextSurah() {
        guard let currentSurah = currentSurah,
              let _ = currentReciter else {
            stop()
            return
        }
        
        // Find next surah (1-114)
        let nextSurahNumber = currentSurah.number + 1
        guard nextSurahNumber <= 114 else {
            stop()
            return
        }
        
        // Notify UI to load next surah
        NotificationCenter.default.post(
            name: NSNotification.Name("LoadNextSurah"),
            object: nextSurahNumber
        )
    }
    
    func play() {
        audioPlayer?.play()
        isPlaying = true
    }
    
    func pause() {
        audioPlayer?.pause()
        isPlaying = false
    }
    
    func stop() {
        audioPlayer?.stop()
        audioPlayer = nil
        isPlaying = false
        playbackTimer?.invalidate()
        playbackTimer = nil
    }
    
    private func getAudioURL(surah: Int, ayah: Int, reciter: Reciter) -> URL {
        let paddedSurah = String(format: "%03d", surah)
        let paddedAyah = String(format: "%03d", ayah)
        let reciterFolder = getReciterFolder(for: reciter)
        return URL(string: "https://everyayah.com/data/\(reciterFolder)/\(paddedSurah)\(paddedAyah).mp3")!
    }
    
    private func getReciterFolder(for reciter: Reciter) -> String {
        switch reciter.id {
        case 7: return "Alafasy_128kbps"
        case 2: return "Abdul_Basit_Murattal_192kbps"
        case 3: return "Abdurrahmaan_As-Sudais_192kbps"
        case 6: return "MaherAlMuaiqly128kbps"
        case 5: return "Ghamadi_40kbps"
        default: return "Alafasy_128kbps"
        }
    }
}

extension SeamlessAudioPlayer: AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            if self.currentAyahIndex < self.ayahs.count - 1 {
                self.currentAyahIndex += 1
                let nextAyahNumber = self.currentAyahIndex + 1
                self.playAyah(ayahNumber: nextAyahNumber)
            } else {
                self.isPlaying = false
                self.loadNextSurah()
            }
        }
    }
}
