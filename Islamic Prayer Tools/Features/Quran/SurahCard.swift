//
//  SurahCard.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import SwiftUI

struct SurahCard: View {
    let surah: Surah
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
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
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
