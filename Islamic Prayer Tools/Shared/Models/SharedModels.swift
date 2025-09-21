//
//  SharedModels.swift
//  Islamic Prayer Tools
//
//  Created by Korme Kedir on 8/26/25.
//

import Foundation
import CoreLocation

// MARK: - User Models
struct User: Codable, Identifiable {
    let id: String
    let email: String
    let role: UserRole
    let profile: UserProfile
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case email, role, profile, createdAt, updatedAt
    }
}

enum UserRole: String, Codable, CaseIterable {
    case user = "user"
    case staff = "staff"
    case admin = "admin"
}

struct UserProfile: Codable {
    let name: String
    let location: Location
    let preferences: UserPreferences
}

struct Location: Codable {
    let latitude: Double
    let longitude: Double
    let city: String
    let country: String
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct UserPreferences: Codable {
    let calculationMethod: String
    let madhab: String
    let notifications: Bool
}

// MARK: - Mosque Models
struct Mosque: Codable, Identifiable {
    let id: String
    let name: String
    let address: String
    let coordinate: CLLocationCoordinate2D
    var distance: Double? // Made mutable for distance calculation
    let rating: Double?
    let isOpen: Bool?
    let phoneNumber: String?
    let website: String?
    let location: MosqueLocation?
    let contact: MosqueContact?
    let verified: Bool?
    let addedBy: String?
    let createdAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case name, address, location, contact, verified, addedBy, createdAt
        case latitude, longitude, distance, rating, isOpen, phoneNumber, website
    }
    
    init(id: String, name: String, address: String, coordinate: CLLocationCoordinate2D, distance: Double? = nil, rating: Double? = nil, isOpen: Bool? = nil, phoneNumber: String? = nil, website: String? = nil, location: MosqueLocation? = nil, contact: MosqueContact? = nil, verified: Bool? = nil, addedBy: String? = nil, createdAt: Date? = nil) {
        self.id = id
        self.name = name
        self.address = address
        self.coordinate = coordinate
        self.distance = distance
        self.rating = rating
        self.isOpen = isOpen
        self.phoneNumber = phoneNumber
        self.website = website
        self.location = location
        self.contact = contact
        self.verified = verified
        self.addedBy = addedBy
        self.createdAt = createdAt
    }
    
    // Mutating function to update distance
    mutating func updateDistance(_ newDistance: Double) {
        self.distance = newDistance
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        address = try container.decode(String.self, forKey: .address)
        
        if let latitude = try container.decodeIfPresent(Double.self, forKey: .latitude),
           let longitude = try container.decodeIfPresent(Double.self, forKey: .longitude) {
            coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        } else if let location = try container.decodeIfPresent(MosqueLocation.self, forKey: .location) {
            coordinate = location.coordinate
        } else {
            coordinate = CLLocationCoordinate2D(latitude: 0, longitude: 0)
        }
        
        distance = try container.decodeIfPresent(Double.self, forKey: .distance)
        rating = try container.decodeIfPresent(Double.self, forKey: .rating)
        isOpen = try container.decodeIfPresent(Bool.self, forKey: .isOpen)
        phoneNumber = try container.decodeIfPresent(String.self, forKey: .phoneNumber)
        website = try container.decodeIfPresent(String.self, forKey: .website)
        location = try container.decodeIfPresent(MosqueLocation.self, forKey: .location)
        contact = try container.decodeIfPresent(MosqueContact.self, forKey: .contact)
        verified = try container.decodeIfPresent(Bool.self, forKey: .verified)
        addedBy = try container.decodeIfPresent(String.self, forKey: .addedBy)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(address, forKey: .address)
        try container.encode(coordinate.latitude, forKey: .latitude)
        try container.encode(coordinate.longitude, forKey: .longitude)
        try container.encodeIfPresent(distance, forKey: .distance)
        try container.encodeIfPresent(rating, forKey: .rating)
        try container.encodeIfPresent(isOpen, forKey: .isOpen)
        try container.encodeIfPresent(phoneNumber, forKey: .phoneNumber)
        try container.encodeIfPresent(website, forKey: .website)
        try container.encodeIfPresent(location, forKey: .location)
        try container.encodeIfPresent(contact, forKey: .contact)
        try container.encodeIfPresent(verified, forKey: .verified)
        try container.encodeIfPresent(addedBy, forKey: .addedBy)
        try container.encodeIfPresent(createdAt, forKey: .createdAt)
    }
}

struct MosqueLocation: Codable {
    let type: String
    let coordinates: [Double] // [longitude, latitude]
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: coordinates[1], longitude: coordinates[0])
    }
}

struct MosqueContact: Codable {
    let phone: String?
    let website: String?
}

// MARK: - Quran Models
struct QuranVerse: Codable, Identifiable {
    let id: String
    let surah: Int
    let ayah: Int
    let arabicText: String
    let translation: String
    let transliteration: String
    let featured: Bool
    let addedBy: String
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case surah, ayah, arabicText, translation, transliteration, featured, addedBy
    }
}

// MARK: - Reciter Models
struct Reciter: Identifiable, Codable, Hashable {
    let id: Int
    let name: String
    let arabicName: String
    let audioURL: String?
    
    init(id: Int, name: String, arabicName: String, audioURL: String? = nil) {
        self.id = id
        self.name = name
        self.arabicName = arabicName
        self.audioURL = audioURL
    }
}

// MARK: - Hadith Models
struct Hadith: Codable, Identifiable, Hashable {
    let id: String
    let collection: String
    let book: String
    let chapter: String
    let hadithNumber: String
    let arabicText: String
    let translation: String
    let narrator: String
    let grade: String
    let reference: String
    let featured: Bool?
    let addedBy: String?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case collection, book, chapter, hadithNumber, arabicText, translation, narrator, grade, reference, featured, addedBy
    }
    
    init(id: String, collection: String, book: String, chapter: String, hadithNumber: String, arabicText: String, translation: String, narrator: String, grade: String, reference: String, featured: Bool? = nil, addedBy: String? = nil) {
        self.id = id
        self.collection = collection
        self.book = book
        self.chapter = chapter
        self.hadithNumber = hadithNumber
        self.arabicText = arabicText
        self.translation = translation
        self.narrator = narrator
        self.grade = grade
        self.reference = reference
        self.featured = featured
        self.addedBy = addedBy
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: Hadith, rhs: Hadith) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Event Models
struct Event: Codable, Identifiable {
    let id: String
    let title: String
    let description: String
    let eventType: EventType
    let startDate: Date
    let endDate: Date
    let location: EventLocation
    let isActive: Bool
    let createdBy: String
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case title, description, eventType, startDate, endDate, location, isActive, createdBy, createdAt, updatedAt
    }
}

enum EventType: String, Codable, CaseIterable {
    case holiday = "holiday"
    case prayer = "prayer"
    case special = "special"
    case recommended = "recommended"
    case observance = "observance"
    case islamicHoliday = "islamic_holiday"
    case communityEvent = "community_event"
    case educational = "educational"
    case communityServices = "community_services"
    case youthSports = "youth_sports"
    case faithPrograms = "faith_programs"
    case socialJustice = "social_justice"
    case accessServices = "access_services"
    case healthAdvocacy = "health_advocacy"
    case environmentClimate = "environment_climate"
    case drugViolencePrevention = "drug_violence_prevention"
    case voterEducation = "voter_education"
    case mentalHealth = "mental_health"
    case youthEducation = "youth_education"
    
    var displayName: String {
        switch self {
        case .holiday: return "Holiday"
        case .prayer: return "Prayer"
        case .special: return "Special"
        case .recommended: return "Recommended"
        case .observance: return "Observance"
        case .islamicHoliday: return "Islamic Holiday"
        case .communityEvent: return "Community Event"
        case .educational: return "Educational"
        case .communityServices: return "Community Services"
        case .youthSports: return "Youth Sports"
        case .faithPrograms: return "Faith Programs"
        case .socialJustice: return "Social Justice"
        case .accessServices: return "Access Services"
        case .healthAdvocacy: return "Health Advocacy"
        case .environmentClimate: return "Environment & Climate"
        case .drugViolencePrevention: return "Drug & Violence Prevention"
        case .voterEducation: return "Voter Education"
        case .mentalHealth: return "Mental Health"
        case .youthEducation: return "Youth Education"
        }
    }
}

struct EventLocation: Codable {
    let name: String
    let address: String
    let coordinates: [Double] // [longitude, latitude]
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: coordinates[1], longitude: coordinates[0])
    }
}

// MARK: - API Response Models
struct APIResponse<T: Codable>: Codable {
    let success: Bool
    let data: T?
    let message: String?
    let error: String?
}

struct PaginatedResponse<T: Codable>: Codable {
    let data: [T]
    let pagination: Pagination
}

struct Pagination: Codable {
    let page: Int
    let limit: Int
    let total: Int
    let pages: Int
}

// MARK: - Contact Models
struct ContactSubmission: Codable, Identifiable {
    let id: String
    let name: String
    let email: String
    let subject: String
    let message: String
    let status: ContactStatus
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case name, email, subject, message, status, createdAt
    }
}

enum ContactStatus: String, Codable, CaseIterable {
    case pending = "pending"
    case responded = "responded"
    case closed = "closed"
}

// MARK: - Utility Models
struct SeededRandomGenerator {
    private var state: UInt64
    
    init(seed: UInt64) {
        self.state = seed
    }
    
    mutating func next() -> UInt64 {
        state = state &* 1103515245 &+ 12345
        return state
    }
}

