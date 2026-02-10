import SwiftUI
import UserNotifications

@main
struct TodayApp: App {
    @StateObject private var authStateManager = AuthStateManager()

    init() {
        // Initialize Firebase
        _ = FirebaseManager.shared

        // Request notification permissions on launch
        requestNotificationPermissions()
        // Schedule daily reminders
        scheduleDailyReminders()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authStateManager)
                .preferredColorScheme(.dark) // Force dark mode
                .onAppear {
                    // Preload social data in background if user is authenticated
                    Task {
                        await preloadSocialData()
                    }
                }
        }
    }

    private func preloadSocialData() async {
        // Only preload if user is authenticated
        guard let userId = authStateManager.currentUserProfile?.uid else { return }

        print("🔄 Preloading social data in background...")

        // Initialize services
        let friendsService = FriendsService(userId: userId)
        let socialDataService = SocialDataService(userId: userId)

        // Preload friends list and feed data
        // This happens in background so social tab loads instantly
        do {
            try await socialDataService.shareTodaysSummary()
            let friendIds = friendsService.friends.map { $0.uid }
            await socialDataService.refreshFeed(friendIds: friendIds)
            print("✅ Social data preloaded successfully")
        } catch {
            print("⚠️ Error preloading social data: \(error.localizedDescription)")
        }
    }
    
    private func requestNotificationPermissions() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("Notification permission granted")
            } else if let error = error {
                print("Notification error: \(error)")
            }
        }
    }
    
    private func scheduleDailyReminders() {
        let center = UNUserNotificationCenter.current()
        
        // Remove old notifications
        center.removeAllPendingNotificationRequests()
        
        // Morning reminder (10 AM)
        let morningContent = UNMutableNotificationContent()
        morningContent.title = "Good morning! ☀️"
        morningContent.body = "How's your day going so far?"
        morningContent.sound = .default
        
        var morningComponents = DateComponents()
        morningComponents.hour = 10
        morningComponents.minute = 0
        
        let morningTrigger = UNCalendarNotificationTrigger(dateMatching: morningComponents, repeats: true)
        let morningRequest = UNNotificationRequest(
            identifier: "morning-reminder",
            content: morningContent,
            trigger: morningTrigger
        )
        
        // Evening reminder (8 PM)
        let eveningContent = UNMutableNotificationContent()
        eveningContent.title = "How was today? 🌙"
        eveningContent.body = "Take a moment to rate your day"
        eveningContent.sound = .default
        
        var eveningComponents = DateComponents()
        eveningComponents.hour = 20
        eveningComponents.minute = 0
        
        let eveningTrigger = UNCalendarNotificationTrigger(dateMatching: eveningComponents, repeats: true)
        let eveningRequest = UNNotificationRequest(
            identifier: "evening-reminder",
            content: eveningContent,
            trigger: eveningTrigger
        )
        
        // Schedule both
        center.add(morningRequest) { error in
            if let error = error {
                print("Morning notification error: \(error)")
            } else {
                print("Morning reminder scheduled for 10 AM")
            }
        }
        
        center.add(eveningRequest) { error in
            if let error = error {
                print("Evening notification error: \(error)")
            } else {
                print("Evening reminder scheduled for 8 PM")
            }
        }
    }
}
