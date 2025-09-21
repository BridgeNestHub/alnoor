//
//  HadithDetailView.swift
//  Islamic Prayer Tools
//
//  Created by Assistant on 8/31/25.
//

import SwiftUI

struct HadithDetailView: View {
    let hadith: Hadith
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Islamic Header with Decorative Elements
                VStack(spacing: 12) {
                    Text("☆ بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ☆")
                        .font(.title3)
                        .foregroundColor(.green.opacity(0.8))
                        .multilineTextAlignment(.center)
                    
                    Text("🕌 حَدِيثُ الجُمُعَة • Friday Hadith")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    HStack {
                        Image(systemName: "book.closed")
                        Text(hadith.collection)
                            .font(.headline)
                        Image(systemName: "book.closed")
                    }
                    .foregroundColor(.blue)
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.systemBackground))
                        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
                )
                .padding(.horizontal)
                
                // Arabic Text with Decorative Circle
                if !hadith.arabicText.isEmpty {
                    VStack(spacing: 16) {
                        HStack {
                            Text("✦")
                            Text("النَّصُّ العَرَبِيُ")
                                .font(.headline)
                                .fontWeight(.semibold)
                            Text("✦")
                        }
                        .foregroundColor(.green)
                        
                        ZStack {
                            Circle()
                                .stroke(
                                    LinearGradient(
                                        colors: [.green.opacity(0.3), .blue.opacity(0.3)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 3
                                )
                                .frame(width: min(UIScreen.main.bounds.width - 80, 300))
                            
                            VStack {
                                Text("⚜")
                                    .font(.title2)
                                    .foregroundColor(.green.opacity(0.6))
                                
                                Text(hadith.arabicText)
                                    .font(.title2)
                                    .fontWeight(.medium)
                                    .multilineTextAlignment(.center)
                                    .environment(\.layoutDirection, .rightToLeft)
                                    .padding()
                                
                                Text("⚜")
                                    .font(.title2)
                                    .foregroundColor(.green.opacity(0.6))
                            }
                            .frame(width: min(UIScreen.main.bounds.width - 100, 280))
                        }
                    }
                    .padding(.horizontal)
                }
                
                // Translation with Elegant Styling
                VStack(spacing: 12) {
                    HStack {
                        Text("✨")
                        Text("Translation")
                            .font(.headline)
                            .fontWeight(.semibold)
                        Text("✨")
                    }
                    .foregroundColor(.blue)
                    
                    Text(hadith.translation)
                        .font(.body)
                        .lineSpacing(4)
                        .multilineTextAlignment(.leading)
                        .padding(20)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(
                                    LinearGradient(
                                        colors: [.blue.opacity(0.05), .green.opacity(0.05)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(.blue.opacity(0.2), lineWidth: 1)
                                )
                        )
                }
                .padding(.horizontal)
                
                // Hadith Attribution with Islamic Styling
                VStack(spacing: 16) {
                    HStack {
                        Text("📜")
                        Text("المَرْجِع • Attribution")
                            .font(.headline)
                            .fontWeight(.semibold)
                        Text("📜")
                    }
                    .foregroundColor(.orange)
                    
                    VStack(spacing: 12) {
                        HStack {
                            Text("📿")
                            Text("Narrator:")
                                .fontWeight(.semibold)
                            Spacer()
                            Text(hadith.narrator)
                                .foregroundColor(.primary)
                                .fontWeight(.medium)
                        }
                        
                        Divider()
                        
                        HStack {
                            Text("✓")
                            Text("Grade:")
                                .fontWeight(.semibold)
                            Spacer()
                            Text(hadith.grade)
                                .foregroundColor(hadith.grade.contains("Sahih") ? .green : .orange)
                                .fontWeight(.bold)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill((hadith.grade.contains("Sahih") ? Color.green : Color.orange).opacity(0.1))
                                )
                        }
                        
                        Divider()
                        
                        HStack {
                            Text("📚")
                            Text("Reference:")
                                .fontWeight(.semibold)
                            Spacer()
                            Text(hadith.reference)
                                .foregroundColor(.blue)
                                .fontWeight(.medium)
                        }
                        
                        if !hadith.hadithNumber.isEmpty {
                            Divider()
                            
                            HStack {
                                Text("#")
                                Text("Number:")
                                    .fontWeight(.semibold)
                                Spacer()
                                Text(hadith.hadithNumber)
                                    .foregroundColor(.secondary)
                                    .fontWeight(.medium)
                            }
                        }
                    }
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.systemBackground))
                        .shadow(color: .black.opacity(0.1), radius: 6, x: 0, y: 3)
                )
                .padding(.horizontal)
                
                // Friday Blessing
                VStack(spacing: 12) {
                    Text("☆ جُمُعَةٌ مُبَارَكَةٌ ☆")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    
                    Text("May Allah accept our prayers and grant us the blessings of this blessed Friday. آمين")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .italic()
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(
                            LinearGradient(
                                colors: [.green.opacity(0.05), .blue.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(.green.opacity(0.2), lineWidth: 1)
                        )
                )
                .padding(.horizontal)
                
                Spacer(minLength: 30)
            }
            .padding(.vertical, 20)
        }
        .background(
            LinearGradient(
                colors: [.clear, .green.opacity(0.02), .blue.opacity(0.02)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

#Preview {
    HadithDetailView(hadith: Hadith(
        id: "juma-1",
        collection: "Sahih Bukhari",
        book: "Book of Friday Prayer",
        chapter: "The obligation of Friday prayer",
        hadithNumber: "876",
        arabicText: "مَن تَرَكَ ثَلاثَ جُمُعاتٍ تَهاوُناً طَبَعَ اللَّهُ عَلى قَلبِهِ",
        translation: "Whoever misses three Friday prayers out of negligence, Allah will seal his heart.",
        narrator: "Abu Ja'd",
        grade: "Sahih (Authentic)",
        reference: "Bukhari 876"
    ))
}