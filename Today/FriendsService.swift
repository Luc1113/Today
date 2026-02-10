import Foundation
import FirebaseFirestore
import Combine
import UserNotifications

class FriendsService: ObservableObject {
    private let db: Firestore
    private let currentUserId: String

    @Published var friends: [UserProfile] = []
    @Published var pendingRequests: [FriendRequest] = []
    @Published var isLoading = false

    private var friendsListener: ListenerRegistration?
    private var requestsListener: ListenerRegistration?
    private var statusListeners: [String: ListenerRegistration] = [:]  // Track status listeners per friend

    init(userId: String) {
        self.db = FirebaseManager.shared.db
        self.currentUserId = userId
        setupListeners()
    }

    // MARK: - Listeners
    private func setupListeners() {
        // Listen for accepted friendships involving current user
        // Note: We need to listen for friendships where current user is either userId1 or userId2
        // Since Firestore doesn't support OR queries efficiently, we'll use a polling approach instead
        // or just load friends list once on init and refresh on specific actions

        // For now, let's not use a real-time listener for friendships to avoid performance issues
        // Instead, load friends list once on init
        Task {
            await self.loadFriendsList()
        }

        // Listen for pending friend requests
        requestsListener = db.collection("users").document(currentUserId)
            .collection("friendRequests")
            .whereField("status", isEqualTo: "pending")
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }

                if let error = error {
                    print("Error listening to requests: \(error.localizedDescription)")
                    return
                }

                guard let documents = snapshot?.documents else { return }

                Task { @MainActor in
                    self.pendingRequests = documents.compactMap { doc in
                        try? doc.data(as: FriendRequest.self)
                    }
                }
            }
    }

    // MARK: - Search Users
    func searchUsersByUsername(_ query: String) async throws -> [UserProfile] {
        let lowercaseQuery = query.lowercased()

        let snapshot = try await db.collection("users")
            .whereField("username", isGreaterThanOrEqualTo: lowercaseQuery)
            .whereField("username", isLessThanOrEqualTo: lowercaseQuery + "\u{f8ff}")
            .limit(to: 20)
            .getDocuments()

        return snapshot.documents.compactMap { doc in
            try? doc.data(as: UserProfile.self)
        }.filter { $0.uid != currentUserId }
    }

    func searchUserByFriendCode(_ code: String) async throws -> UserProfile? {
        guard code.isValidFriendCode() else {
            throw FriendError.invalidFriendCode
        }

        let snapshot = try await db.collection("users")
            .whereField("friendCode", isEqualTo: code)
            .limit(to: 1)
            .getDocuments()

        guard let document = snapshot.documents.first else {
            return nil
        }

        let profile = try document.data(as: UserProfile.self)
        return profile.uid != currentUserId ? profile : nil
    }

    // MARK: - Friend Requests
    func sendFriendRequest(to userId: String, message: String? = nil) async throws {
        // Check if friendship already exists
        let friendshipId = Friendship.createId(userId1: currentUserId, userId2: userId)
        let friendshipDoc = try await db.collection("friendships").document(friendshipId).getDocument()

        if friendshipDoc.exists {
            throw FriendError.alreadyFriends
        }

        // Get current user profile
        let currentUserDoc = try await db.collection("users").document(currentUserId).getDocument()
        guard let currentUserProfile = try? currentUserDoc.data(as: UserProfile.self) else {
            throw FriendError.profileNotFound
        }

        // Create friend request
        let request = FriendRequest(
            id: UUID().uuidString,
            fromUserId: currentUserId,
            fromUsername: currentUserProfile.username,
            fromDisplayName: currentUserProfile.effectiveDisplayName,
            status: .pending,
            createdAt: Date(),
            message: message
        )

        // Add to recipient's requests subcollection
        try db.collection("users").document(userId)
            .collection("friendRequests").document(request.id)
            .setData(from: request)

        // Create pending friendship
        let friendship = Friendship(
            id: friendshipId,
            userId1: currentUserId,
            userId2: userId,
            status: .pending,
            initiatedBy: currentUserId,
            createdAt: Date(),
            acceptedAt: nil
        )

        try db.collection("friendships").document(friendshipId).setData(from: friendship)
    }

    func acceptFriendRequest(_ request: FriendRequest) async throws {
        print("🔵 Accepting friend request from \(request.fromUsername)")
        let friendshipId = Friendship.createId(userId1: currentUserId, userId2: request.fromUserId)
        print("   Friendship ID: \(friendshipId)")

        // Update friendship status
        print("   Updating friendship status to accepted...")
        try await db.collection("friendships").document(friendshipId).updateData([
            "status": "accepted",
            "acceptedAt": Date()
        ])
        print("   ✅ Friendship status updated")

        // Update request status
        print("   Updating request status...")
        try await db.collection("users").document(currentUserId)
            .collection("friendRequests").document(request.id)
            .updateData(["status": "accepted"])
        print("   ✅ Request status updated")

        // Increment friend count for both users
        print("   Incrementing friend counts...")
        try await db.collection("users").document(currentUserId).updateData([
            "friendCount": FieldValue.increment(Int64(1))
        ])

        try await db.collection("users").document(request.fromUserId).updateData([
            "friendCount": FieldValue.increment(Int64(1))
        ])
        print("   ✅ Friend counts incremented")
        print("🎉 Friend request accepted successfully!")

        // Reload friends list to show new friend
        await loadFriendsList()
    }

    func rejectFriendRequest(_ request: FriendRequest) async throws {
        let friendshipId = Friendship.createId(userId1: currentUserId, userId2: request.fromUserId)

        // Delete friendship
        try await db.collection("friendships").document(friendshipId).delete()

        // Update request status
        try await db.collection("users").document(currentUserId)
            .collection("friendRequests").document(request.id)
            .updateData(["status": "rejected"])
    }

    func removeFriend(_ userId: String) async throws {
        let friendshipId = Friendship.createId(userId1: currentUserId, userId2: userId)

        // Delete friendship
        try await db.collection("friendships").document(friendshipId).delete()

        // Decrement friend count for both users
        try await db.collection("users").document(currentUserId).updateData([
            "friendCount": FieldValue.increment(Int64(-1))
        ])

        try await db.collection("users").document(userId).updateData([
            "friendCount": FieldValue.increment(Int64(-1))
        ])

        // Reload friends list
        await loadFriendsList()
    }

    // MARK: - Load Friends
    private func loadFriendsList() async {
        do {
            // Query friendships where current user is userId1
            let snapshot1 = try await db.collection("friendships")
                .whereField("status", isEqualTo: "accepted")
                .whereField("userId1", isEqualTo: currentUserId)
                .getDocuments()

            // Query friendships where current user is userId2
            let snapshot2 = try await db.collection("friendships")
                .whereField("status", isEqualTo: "accepted")
                .whereField("userId2", isEqualTo: currentUserId)
                .getDocuments()

            // Combine both snapshots
            let allDocs = snapshot1.documents + snapshot2.documents

            // Get friend user IDs
            let friendIds = allDocs.compactMap { doc -> String? in
                guard let friendship = try? doc.data(as: Friendship.self) else { return nil }
                return friendship.otherUserId(currentUserId: currentUserId)
            }.filter { $0 != currentUserId }

            // Fetch friend profiles
            if friendIds.isEmpty {
                await MainActor.run {
                    self.friends = []
                }
                return
            }

            // Batch fetch friends (Firestore limits 'in' queries to 10)
            let batches = stride(from: 0, to: friendIds.count, by: 10).map {
                Array(friendIds[$0..<min($0 + 10, friendIds.count)])
            }

            var allFriends: [UserProfile] = []

            for batch in batches {
                let batchSnapshot = try await db.collection("users")
                    .whereField("uid", in: batch)
                    .getDocuments()

                let batchFriends = batchSnapshot.documents.compactMap { doc in
                    try? doc.data(as: UserProfile.self)
                }

                allFriends.append(contentsOf: batchFriends)
            }

            await MainActor.run {
                self.friends = allFriends.sorted { $0.lastActive > $1.lastActive }
                // Set up status listeners for each friend
                self.setupStatusListeners()
            }
        } catch {
            print("Error loading friends: \(error.localizedDescription)")
        }
    }

    // MARK: - Status Change Notifications
    private func setupStatusListeners() {
        // Remove old listeners
        statusListeners.values.forEach { $0.remove() }
        statusListeners.removeAll()

        // Set up listener for each friend
        for friend in friends {
            let listener = db.collection("users")
                .document(friend.uid)
                .addSnapshotListener { [weak self] snapshot, error in
                    guard let self = self,
                          let snapshot = snapshot,
                          snapshot.exists,
                          let profile = try? snapshot.data(as: UserProfile.self) else {
                        return
                    }

                    // Check if status was updated recently (within last 10 seconds)
                    if let lastUpdate = profile.lastStatusUpdate,
                       Date().timeIntervalSince(lastUpdate) < 10 {
                        // Status just changed - send notification
                        self.sendStatusNotification(for: profile)
                    }
                }

            statusListeners[friend.uid] = listener
        }
    }

    private func sendStatusNotification(for profile: UserProfile) {
        print("📢 \(profile.effectiveDisplayName) updated their status: \(profile.statusMessage)")

        let content = UNMutableNotificationContent()
        content.title = "\(profile.effectiveDisplayName) just updated their status!"
        content.body = profile.statusMessage.isEmpty ? "Tap to see" : profile.statusMessage
        content.sound = .default

        // Add custom data to handle tap
        content.userInfo = ["friendId": profile.uid, "type": "status_update"]

        let request = UNNotificationRequest(
            identifier: "status-\(profile.uid)-\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil // Immediate notification
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Error sending notification: \(error.localizedDescription)")
            }
        }
    }

    deinit {
        friendsListener?.remove()
        requestsListener?.remove()
        statusListeners.values.forEach { $0.remove() }
    }
}

// MARK: - Friend Errors
enum FriendError: LocalizedError {
    case invalidFriendCode
    case alreadyFriends
    case profileNotFound

    var errorDescription: String? {
        switch self {
        case .invalidFriendCode:
            return "Invalid friend code format"
        case .alreadyFriends:
            return "You are already friends with this user"
        case .profileNotFound:
            return "User profile not found"
        }
    }
}
