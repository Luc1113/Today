import Foundation
import FirebaseFirestore
import Combine

class SocialDataService: ObservableObject {
    private let db: Firestore
    private let currentUserId: String
    private let dataManager: DataManager

    @Published var friendsFeed: [FeedItem] = []
    @Published var isLoading = false

    private var feedListener: ListenerRegistration?

    init(userId: String) {
        self.db = FirebaseManager.shared.db
        self.currentUserId = userId
        self.dataManager = DataManager.shared
    }

    // MARK: - Share Data
    func shareTodaysSummary() async throws {
        let today = Date()

        // Get today's entry
        guard let todayEntry = dataManager.getEntry(for: today) else {
            print("No entry for today to share")
            return
        }

        // Get last 7 days ratings
        let weekRatings = dataManager.getLast7DaysRatings()

        // Get current user's status message
        let userDoc = try await db.collection("users").document(currentUserId).getDocument()
        let userProfile = try? userDoc.data(as: UserProfile.self)

        // Check privacy settings
        guard let profile = userProfile, profile.privacySettings.shareRatings else {
            print("Privacy settings: sharing disabled")
            return
        }

        // Create daily summary with full wellness data
        let summary = DailySummary(
            date: today,
            rating: todayEntry.rating,
            weekRatings: weekRatings,
            statusMessage: profile.privacySettings.shareStatus ? profile.statusMessage : nil,
            lastUpdated: Date(),
            waterGlasses: todayEntry.tracking.waterGlasses,
            sleepHours: todayEntry.tracking.sleepHours,
            exerciseMinutes: todayEntry.tracking.exerciseMinutes,
            mealsCount: todayEntry.tracking.mealsCount,
            notes: todayEntry.tracking.notes.isEmpty ? nil : todayEntry.tracking.notes
        )

        // Upload using the shared function that includes wellness data
        try await uploadDailySummary(summary)

        print("✅ Shared today's summary")
    }

    func updateStatusMessage(_ message: String) async throws {
        try await db.collection("users").document(currentUserId).updateData([
            "statusMessage": message,
            "lastStatusUpdate": Date(),  // Track when status changed
            "lastActive": Date()
        ])

        // Re-share today's summary with new status
        try await shareTodaysSummary()
    }

    // MARK: - Fetch Feed
    func fetchFriendsFeed(friendIds: [String]) async throws -> [FeedItem] {
        guard !friendIds.isEmpty else {
            return []
        }

        var feedItems: [FeedItem] = []

        // Fetch each friend's latest summary
        for friendId in friendIds {
            do {
                // Get friend's profile
                let userDoc = try await db.collection("users").document(friendId).getDocument()
                guard let profile = try? userDoc.data(as: UserProfile.self) else {
                    continue
                }

                // Get their latest summary (from last 7 days)
                let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
                let summariesSnapshot = try await db.collection("sharedSummaries")
                    .document(friendId)
                    .collection("dailySummaries")
                    .whereField("date", isGreaterThan: sevenDaysAgo)
                    .order(by: "date", descending: true)
                    .limit(to: 1)
                    .getDocuments()

                if let latestDoc = summariesSnapshot.documents.first {
                    let data = latestDoc.data()
                    let date = (data["date"] as? Timestamp)?.dateValue() ?? Date()
                    let rating = data["rating"] as? Int
                    let weekRatings = data["weekRatings"] as? [Int] ?? []
                    let statusMessage = data["statusMessage"] as? String
                    let lastUpdated = (data["lastUpdated"] as? Timestamp)?.dateValue() ?? Date()

                    let feedItem = FeedItem(
                        id: friendId,
                        userId: friendId,
                        username: profile.username,
                        displayName: profile.displayName,
                        date: date,
                        rating: rating,
                        weekRatings: weekRatings,
                        statusMessage: statusMessage?.isEmpty == true ? nil : statusMessage,
                        lastUpdated: lastUpdated
                    )

                    feedItems.append(feedItem)
                }
            } catch {
                print("Error fetching data for friend \(friendId): \(error.localizedDescription)")
            }
        }

        // Sort by last updated (most recent first)
        return feedItems.sorted { $0.lastUpdated > $1.lastUpdated }
    }

    func refreshFeed(friendIds: [String]) async {
        await MainActor.run {
            isLoading = true
        }

        do {
            let feed = try await fetchFriendsFeed(friendIds: friendIds)
            await MainActor.run {
                self.friendsFeed = feed
                self.isLoading = false
            }
        } catch {
            print("Error refreshing feed: \(error.localizedDescription)")
            await MainActor.run {
                self.isLoading = false
            }
        }
    }

    // MARK: - Privacy Settings
    func updatePrivacySettings(_ settings: PrivacySettings) async throws {
        try await db.collection("users").document(currentUserId).updateData([
            "privacySettings.shareRatings": settings.shareRatings,
            "privacySettings.shareWeeklySummary": settings.shareWeeklySummary,
            "privacySettings.shareStatus": settings.shareStatus,
            "privacySettings.allowPhoneDiscovery": settings.allowPhoneDiscovery
        ])
    }

    // MARK: - Auto Sync
    func setupAutoSync() {
        // Listen for local data changes
        NotificationCenter.default.addObserver(
            forName: .dayEntryUpdated,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task {
                try? await self?.shareTodaysSummary()
            }
        }
    }

    // MARK: - Backup
    func uploadDailySummary(_ summary: DailySummary) async throws {
        let iso = ISO8601DateFormatter()
        let dateString = iso.string(from: summary.date)

        var summaryData: [String: Any] = [
            "date": summary.date,
            "rating": summary.rating,
            "weekRatings": summary.weekRatings,
            "statusMessage": summary.statusMessage ?? "",
            "lastUpdated": summary.lastUpdated
        ]

        // Add wellness tracking data if present
        if let waterGlasses = summary.waterGlasses {
            summaryData["waterGlasses"] = waterGlasses
        }
        if let sleepHours = summary.sleepHours {
            summaryData["sleepHours"] = sleepHours
        }
        if let exerciseMinutes = summary.exerciseMinutes {
            summaryData["exerciseMinutes"] = exerciseMinutes
        }
        if let mealsCount = summary.mealsCount {
            summaryData["mealsCount"] = mealsCount
        }
        if let notes = summary.notes {
            summaryData["notes"] = notes
        }

        try await db.collection("sharedSummaries")
            .document(currentUserId)
            .collection("dailySummaries")
            .document(dateString)
            .setData(summaryData, merge: true)
    }

    // MARK: - Restore from Backup
    func downloadBackedUpSummaries() async throws -> [DailySummary] {
        print("🔄 Downloading backed-up data from Firebase...")

        let snapshot = try await db.collection("sharedSummaries")
            .document(currentUserId)
            .collection("dailySummaries")
            .order(by: "date", descending: false)
            .getDocuments()

        var summaries: [DailySummary] = []

        for document in snapshot.documents {
            let data = document.data()

            guard let date = (data["date"] as? Timestamp)?.dateValue(),
                  let rating = data["rating"] as? Int else {
                print("⚠️ Skipping invalid document: \(document.documentID)")
                continue
            }

            let weekRatings = data["weekRatings"] as? [Int] ?? []
            let statusMessage = data["statusMessage"] as? String
            let lastUpdated = (data["lastUpdated"] as? Timestamp)?.dateValue() ?? Date()

            // Parse wellness tracking data
            let waterGlasses = data["waterGlasses"] as? Int
            let sleepHours = data["sleepHours"] as? Double
            let exerciseMinutes = data["exerciseMinutes"] as? Int
            let mealsCount = data["mealsCount"] as? Int
            let notes = data["notes"] as? String

            let summary = DailySummary(
                date: date,
                rating: rating,
                weekRatings: weekRatings,
                statusMessage: statusMessage,
                lastUpdated: lastUpdated,
                waterGlasses: waterGlasses,
                sleepHours: sleepHours,
                exerciseMinutes: exerciseMinutes,
                mealsCount: mealsCount,
                notes: notes
            )

            summaries.append(summary)
        }

        print("📦 Downloaded \(summaries.count) backed-up entries")
        return summaries
    }
}
