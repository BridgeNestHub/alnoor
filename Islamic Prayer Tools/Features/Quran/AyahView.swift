//
//  AyahView.swift.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import SwiftUI

struct AyahView: View {
    let ayah: Ayah
    let ayahNumber: Int
    let fontSize: CGFloat
    let showArabic: Bool
    let showTranslation: Bool
    let isCurrentlyPlaying: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if showArabic {
                HStack {
                    Text(ayah.arabicText)
                        .font(.system(size: fontSize, design: .serif))
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    
                    Text("﴿\(ayahNumber)﴾")
                        .font(.system(size: fontSize - 2))
                        .foregroundColor(.blue)
                }
            }
            
            if showTranslation {
                Text(ayah.translation)
                    .font(.system(size: fontSize - 2))
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(isCurrentlyPlaying ? Color.blue.opacity(0.1) : Color(.systemBackground))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isCurrentlyPlaying ? Color.blue : Color.clear, lineWidth: 2)
        )
    }
}
