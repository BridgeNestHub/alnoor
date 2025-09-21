//
//  AudioPreloader.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import Foundation
import AVFoundation

class AudioPreloader: ObservableObject {
    private var cache: [String: Data] = [:]
    private var preloadQueue = DispatchQueue(label: "audio.preload", qos: .background)
    private let maxCacheSize = 50 // Maximum number of audio files to cache
    
    func preloadAudio(for surah: Int, ayah: Int, reciter: Reciter, completion: @escaping (Bool) -> Void) {
        let key = cacheKey(surah: surah, ayah: ayah, reciter: reciter)
        
        // Check if already cached
        if cache[key] != nil {
            completion(true)
            return
        }
        
        preloadQueue.async { [weak self] in
            let url = self?.getAudioURL(surah: surah, ayah: ayah, reciter: reciter)
            guard let url = url else {
                DispatchQueue.main.async { completion(false) }
                return
            }
            
            URLSession.shared.dataTask(with: url) { data, response, error in
                guard let data = data, error == nil else {
                    // Try fallback URL
                    if let fallbackURL = self?.getFallbackURL(from: url) {
                        URLSession.shared.dataTask(with: fallbackURL) { fallbackData, _, _ in
                            if let fallbackData = fallbackData {
                                self?.storeInCache(key: key, data: fallbackData)
                                DispatchQueue.main.async { completion(true) }
                            } else {
                                DispatchQueue.main.async { completion(false) }
                            }
                        }.resume()
                    } else {
                        DispatchQueue.main.async { completion(false) }
                    }
                    return
                }
                
                self?.storeInCache(key: key, data: data)
                DispatchQueue.main.async { completion(true) }
            }.resume()
        }
    }
    
    func getCachedAudio(for surah: Int, ayah: Int, reciter: Reciter) -> Data? {
        let key = cacheKey(surah: surah, ayah: ayah, reciter: reciter)
        return cache[key]
    }
    
    func preloadRange(surah: Int, startAyah: Int, endAyah: Int, reciter: Reciter) {
        for ayah in startAyah...min(endAyah, startAyah + 5) { // Preload up to 5 ayahs ahead
            preloadAudio(for: surah, ayah: ayah, reciter: reciter) { _ in }
        }
    }
    
    private func storeInCache(key: String, data: Data) {
        // Manage cache size
        if cache.count >= maxCacheSize {
            // Remove oldest entries (simple FIFO)
            let keysToRemove = Array(cache.keys.prefix(10))
            keysToRemove.forEach { cache.removeValue(forKey: $0) }
        }
        
        cache[key] = data
    }
    
    private func cacheKey(surah: Int, ayah: Int, reciter: Reciter) -> String {
        return "\(surah)-\(ayah)-\(reciter.id)"
    }
    
    private func getAudioURL(surah: Int, ayah: Int, reciter: Reciter) -> URL? {
        let paddedSurah = String(format: "%03d", surah)
        let paddedAyah = String(format: "%03d", ayah)
        let reciterFolder = getReciterFolder(for: reciter)
        return URL(string: "https://everyayah.com/data/\(reciterFolder)/\(paddedSurah)\(paddedAyah).mp3")
    }
    
    private func getReciterFolder(for reciter: Reciter) -> String {
        switch reciter.id {
        case 7: return "MisharyRashidAlafasy/128kbps"
        case 2: return "Abdul_Basit_Murattal_192kbps"
        case 3: return "Abdurrahmaan_As-Sudais_192kbps"
        case 6: return "Maher_AlMuaiqly_128kbps"
        case 5: return "Saad_Al-Ghamdi_64kbps"
        case 9: return "Abu_Bakr_Ash-Shaatree_128kbps"
        case 1: return "Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net"
        default: return "MisharyRashidAlafasy/128kbps"
        }
    }
    
    private func getFallbackURL(from originalURL: URL) -> URL? {
        let components = originalURL.pathComponents
        if components.count >= 2 {
            let fileName = components.last ?? "001001.mp3"
            return URL(string: "https://server8.mp3quran.net/afs/\(fileName)")
        }
        return nil
    }
    
    func clearCache() {
        cache.removeAll()
    }
}