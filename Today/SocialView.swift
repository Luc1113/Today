import SwiftUI

struct SocialView: View {
    @EnvironmentObject var authStateManager: AuthStateManager
    @Environment(\.dismiss) var dismiss
    @State private var showWelcomeSheet = false
    @State private var showAddFriends = false
    @State private var showSettings = false
    @State private var showStatusEdit = false
    @State private var newStatusMessage = ""

    // Services (initialized when authenticated)
    @State private var friendsService: FriendsService?
    @State private var socialDataService: SocialDataService?

    var body: some View {
        Group {
            if authStateManager.isLoading {
                // Show loading state while checking auth
                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    Text("Loading...")
                        .foregroundColor(.white.opacity(0.7))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if authStateManager.isAuthenticated, let profile = authStateManager.currentUserProfile {
                authenticatedView
                    .onAppear {
                        print("🎉 SocialView: Showing authenticated view for @\(profile.username)")
                        initializeServices(userId: profile.uid)
                    }
            } else {
                unauthenticatedView
                    .onAppear {
                        print("👤 SocialView: Showing unauthenticated view (isAuth: \(authStateManager.isAuthenticated), hasProfile: \(authStateManager.currentUserProfile != nil))")
                    }
            }
        }
    }

    // MARK: - Initialize Services
    private func initializeServices(userId: String) {
        if friendsService == nil {
            friendsService = FriendsService(userId: userId)
        }
        if socialDataService == nil {
            socialDataService = SocialDataService(userId: userId)
            socialDataService?.setupAutoSync()
        }

        // Load initial data
        Task {
            try? await socialDataService?.shareTodaysSummary()
            await refreshFeed()
        }
    }

    // MARK: - Unauthenticated View
    private var unauthenticatedView: some View {
        ScrollView {
            VStack(spacing: 32) {
                Spacer()
                    .frame(height: 60)

                // Title with custom font
                Text("Connect with Friends")
                    .font(.custom("BebasNeue-Regular", size: 42))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)

                // Main card
                VStack(alignment: .leading, spacing: 24) {
                    // Subtitle
                    Text("Track your wellness journey together")
                        .font(.title3)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 8)

                    // Features list
                    VStack(alignment: .leading, spacing: 16) {
                        FeatureRow(icon: "person.2.fill", text: "See how friends are doing")
                        FeatureRow(icon: "chart.line.uptrend.xyaxis", text: "Share your progress")
                        FeatureRow(icon: "icloud.fill", text: "Backup your data")
                    }
                    .padding(.horizontal, 8)

                    // Sign up button
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            showWelcomeSheet = true
                        }
                    }) {
                        HStack {
                            Spacer()
                            Text("Sign Up / Sign In")
                                .font(.headline)
                                .foregroundColor(.white)
                            Spacer()
                        }
                        .padding()
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.38, green: 0.75, blue: 0.40),
                                    Color(red: 0.60, green: 0.84, blue: 0.56)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(16)
                    }
                    .padding(.top, 8)
                }
                .padding(24)
                .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 10)
                .padding(.horizontal, 24)

                // Continue without account link
                Button(action: {
                    // This will be handled by tab selection in ContentView
                }) {
                    HStack(spacing: 8) {
                        Text("Continue without account")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.7))

                        Image(systemName: "arrow.right")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.7))
                    }
                }

                Spacer()
            }
        }
        .sheet(isPresented: $showWelcomeSheet) {
            WelcomeView()
                .presentationDetents([.large])
        }
    }

    // MARK: - Authenticated View
    private var authenticatedView: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 24) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Social")
                            .font(.custom("BebasNeue-Regular", size: 42))
                            .foregroundColor(.white)

                        if let username = authStateManager.currentUserProfile?.username {
                            Text("@\(username)")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.6))
                        }
                    }

                    Spacer()

                    Button(action: {
                        showSettings = true
                    }) {
                        Image(systemName: "gearshape.fill")
                            .font(.title2)
                            .foregroundColor(.white.opacity(0.8))
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)

                // Friend requests badge
                if let requests = friendsService?.pendingRequests, !requests.isEmpty {
                    friendRequestsCard(requests: requests)
                }

                // Status card
                statusCard

                // Add friends button
                addFriendsButton

                // Friends feed
                if let friends = friendsService?.friends, !friends.isEmpty {
                    friendsFeedSection
                } else {
                    emptyFeedState
                }

                Spacer()
                    .frame(height: 100)
            }
        }
        .refreshable {
            await refreshFeed()
        }
        .sheet(isPresented: $showAddFriends) {
            if let service = friendsService {
                AddFriendsView(friendsService: service)
            }
        }
        .sheet(isPresented: $showSettings) {
            if let service = socialDataService, let friends = friendsService {
                SocialSettingsView(socialDataService: service, friendsService: friends)
            }
        }
        .sheet(isPresented: $showStatusEdit) {
            statusEditSheet
        }
    }

    // MARK: - Friend Requests Card
    private func friendRequestsCard(requests: [FriendRequest]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "person.2.fill")
                    .font(.title3)
                    .foregroundColor(Color(red: 0.60, green: 0.84, blue: 0.56))

                Text("Friend Requests")
                    .font(.headline)
                    .foregroundColor(.white)

                Spacer()

                Text("\(requests.count)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(red: 0.60, green: 0.84, blue: 0.56))
                    .cornerRadius(10)
            }

            ForEach(requests.prefix(3)) { request in
                FriendRequestRow(request: request, friendsService: friendsService!)
            }
        }
        .padding()
        .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
        .padding(.horizontal)
    }

    // MARK: - Status Card
    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Status")
                    .font(.headline)
                    .foregroundColor(.white)

                Spacer()

                Button(action: {
                    newStatusMessage = authStateManager.currentUserProfile?.statusMessage ?? ""
                    showStatusEdit = true
                }) {
                    Image(systemName: "pencil")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.6))
                }
            }

            Text(authStateManager.currentUserProfile?.statusMessage != nil && authStateManager.currentUserProfile!.statusMessage.isEmpty == false
                 ? authStateManager.currentUserProfile!.statusMessage
                 : "How are you feeling today?")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.7))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
        .padding(.horizontal)
    }

    // MARK: - Add Friends Button
    private var addFriendsButton: some View {
        Button(action: {
            showAddFriends = true
        }) {
            HStack {
                Image(systemName: "person.badge.plus")
                    .font(.title3)

                Text("Add Friends")
                    .font(.headline)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
            }
            .foregroundColor(.white)
            .padding()
            .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
        }
        .padding(.horizontal)
    }

    // MARK: - Friends Feed Section
    private var friendsFeedSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Friends Activity")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .padding(.horizontal)

            if let feed = socialDataService?.friendsFeed, !feed.isEmpty {
                ForEach(feed) { item in
                    FriendFeedCard(feedItem: item)
                        .padding(.horizontal)
                }
            } else if socialDataService?.isLoading == true {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .frame(maxWidth: .infinity)
                    .padding()
            } else {
                Text("No recent activity from friends")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .padding()
            }
        }
    }

    // MARK: - Empty Feed State
    private var emptyFeedState: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 48))
                .foregroundColor(.white.opacity(0.3))
                .padding(.top, 40)

            Text("No friends yet")
                .font(.title3)
                .fontWeight(.medium)
                .foregroundColor(.white.opacity(0.7))

            Text("Add friends to see their wellness journey")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.5))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Status Edit Sheet
    private var statusEditSheet: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.05, blue: 0.1),
                        Color(red: 0.1, green: 0.05, blue: 0.15)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 24) {
                    TextField("How are you feeling?", text: $newStatusMessage, axis: .vertical)
                        .lineLimit(3...5)
                        .padding()
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(12)
                        .foregroundColor(.white)

                    Button(action: {
                        Task {
                            await updateStatus()
                        }
                    }) {
                        HStack {
                            Spacer()
                            Text("Update Status")
                                .font(.headline)
                                .foregroundColor(.white)
                            Spacer()
                        }
                        .padding()
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.38, green: 0.75, blue: 0.40),
                                    Color(red: 0.60, green: 0.84, blue: 0.56)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(16)
                    }

                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Edit Status")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showStatusEdit = false
                    }
                    .foregroundColor(.white)
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Actions
    private func updateStatus() async {
        await authStateManager.updateStatusMessage(newStatusMessage)
        try? await socialDataService?.updateStatusMessage(newStatusMessage)
        await MainActor.run {
            showStatusEdit = false
        }
    }

    private func refreshFeed() async {
        guard let friendsService = friendsService,
              let socialDataService = socialDataService else { return }

        let friendIds = friendsService.friends.map { $0.uid }
        await socialDataService.refreshFeed(friendIds: friendIds)
    }
}

// MARK: - Feature Row Component
struct FeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(Color(red: 0.60, green: 0.84, blue: 0.56))
                .frame(width: 28)

            Text(text)
                .font(.body)
                .foregroundColor(.white.opacity(0.85))

            Spacer()
        }
    }
}

// MARK: - Friend Request Row
struct FriendRequestRow: View {
    let request: FriendRequest
    let friendsService: FriendsService

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(request.fromDisplayName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)

                Text("@\(request.fromUsername)")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }

            Spacer()

            HStack(spacing: 8) {
                Button(action: {
                    print("👆 Accept button tapped for \(request.fromUsername)")
                    Task {
                        do {
                            try await friendsService.acceptFriendRequest(request)
                            print("✅ Successfully accepted friend request")
                        } catch {
                            print("❌ Error accepting friend request: \(error.localizedDescription)")
                        }
                    }
                }) {
                    Image(systemName: "checkmark")
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(8)
                        .background(Color(red: 0.60, green: 0.84, blue: 0.56))
                        .clipShape(Circle())
                }

                Button(action: {
                    print("👆 Reject button tapped for \(request.fromUsername)")
                    Task {
                        do {
                            try await friendsService.rejectFriendRequest(request)
                            print("✅ Successfully rejected friend request")
                        } catch {
                            print("❌ Error rejecting friend request: \(error.localizedDescription)")
                        }
                    }
                }) {
                    Image(systemName: "xmark")
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(8)
                        .background(Color.red.opacity(0.7))
                        .clipShape(Circle())
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }
}

// MARK: - Friend Row
struct FriendRow: View {
    let friend: UserProfile
    let friendsService: FriendsService
    @State private var showRemoveAlert = false

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(friend.effectiveDisplayName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)

                Text("@\(friend.username)")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))

                Text(timeAgoString(from: friend.lastActive))
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.5))
            }

            Spacer()

            Button(action: {
                showRemoveAlert = true
            }) {
                Image(systemName: "person.fill.xmark")
                    .font(.caption)
                    .foregroundColor(.white)
                    .padding(8)
                    .background(Color.red.opacity(0.7))
                    .clipShape(Circle())
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
        .alert("Remove Friend?", isPresented: $showRemoveAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) {
                Task {
                    do {
                        try await friendsService.removeFriend(friend.uid)
                    } catch {
                        print("❌ Error removing friend: \(error.localizedDescription)")
                    }
                }
            }
        } message: {
            Text("Are you sure you want to remove \(friend.effectiveDisplayName) from your friends?")
        }
    }

    private func timeAgoString(from date: Date) -> String {
        let interval = Date().timeIntervalSince(date)

        if interval < 60 {
            return "Active just now"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "Active \(minutes)m ago"
        } else if interval < 86400 {
            let hours = Int(interval / 3600)
            return "Active \(hours)h ago"
        } else {
            let days = Int(interval / 86400)
            return "Active \(days)d ago"
        }
    }
}
