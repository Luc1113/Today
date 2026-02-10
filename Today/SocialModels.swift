import Foundation

// MARK: - Privacy Settings
struct PrivacySettings: Codable, Equatable {
    var shareRatings: Bool = true
    var shareWeeklySummary: Bool = true
    var shareStatus: Bool = true
    var allowPhoneDiscovery: Bool = false
}

// MARK: - User Profile
struct UserProfile: Codable, Identifiable {
    var id: String // Firebase document ID (same as uid)
    var uid: String
    var username: String
    var displayName: String
    var friendCode: String
    var statusMessage: String
    var lastStatusUpdate: Date?  // Track when status was last changed
    var privacySettings: PrivacySettings
    var phoneNumber: String?
    var createdAt: Date
    var lastActive: Date
    var friendCount: Int

    var effectiveDisplayName: String {
        displayName.isEmpty ? username : displayName
    }

    init(id: String = "", uid: String, username: String, displayName: String, friendCode: String, statusMessage: String = "", lastStatusUpdate: Date? = nil, privacySettings: PrivacySettings = PrivacySettings(), phoneNumber: String? = nil, createdAt: Date = Date(), lastActive: Date = Date(), friendCount: Int = 0) {
        self.id = id
        self.uid = uid
        self.username = username
        self.displayName = displayName
        self.friendCode = friendCode
        self.statusMessage = statusMessage
        self.lastStatusUpdate = lastStatusUpdate
        self.privacySettings = privacySettings
        self.phoneNumber = phoneNumber
        self.createdAt = createdAt
        self.lastActive = lastActive
        self.friendCount = friendCount
    }
}

// MARK: - Friendship
struct Friendship: Codable, Identifiable {
    var id: String // Composite: "{userId1}_{userId2}" sorted alphabetically
    var userId1: String
    var userId2: String
    var status: FriendshipStatus
    var initiatedBy: String
    var createdAt: Date
    var acceptedAt: Date?

    enum FriendshipStatus: String, Codable {
        case pending
        case accepted
    }

    func otherUserId(currentUserId: String) -> String {
        return userId1 == currentUserId ? userId2 : userId1
    }

    static func createId(userId1: String, userId2: String) -> String {
        let sorted = [userId1, userId2].sorted()
        return "\(sorted[0])_\(sorted[1])"
    }
}

// MARK: - Friend Request
struct FriendRequest: Codable, Identifiable {
    var id: String
    var fromUserId: String
    var fromUsername: String
    var fromDisplayName: String
    var status: RequestStatus
    var createdAt: Date
    var message: String?

    enum RequestStatus: String, Codable {
        case pending
        case accepted
        case rejected
    }
}

// MARK: - Daily Summary
struct DailySummary: Codable {
    var date: Date
    var rating: Int
    var weekRatings: [Int]
    var statusMessage: String?
    var lastUpdated: Date

    // Wellness tracking data
    var waterGlasses: Int?
    var sleepHours: Double?
    var exerciseMinutes: Int?
    var mealsCount: Int?
    var notes: String?
}

// MARK: - Feed Item
struct FeedItem: Identifiable {
    let id: String
    let userId: String
    let username: String
    let displayName: String
    let date: Date
    let rating: Int?
    let weekRatings: [Int]
    let statusMessage: String?
    let lastUpdated: Date

    var effectiveDisplayName: String {
        displayName.isEmpty ? username : displayName
    }
}
