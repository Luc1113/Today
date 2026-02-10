import SwiftUI

struct SocialSettingsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authStateManager: AuthStateManager
    @StateObject private var socialDataService: SocialDataService
    @ObservedObject var friendsService: FriendsService

    @State private var privacySettings: PrivacySettings
    @State private var showSignOutAlert = false
    @State private var isUpdating = false
    @State private var showRestoreConfirmation = false
    @State private var isRestoring = false
    @State private var showFriendsList = false

    init(socialDataService: SocialDataService, friendsService: FriendsService) {
        _socialDataService = StateObject(wrappedValue: socialDataService)
        self.friendsService = friendsService
        // Initialize with default settings (will be updated from profile)
        _privacySettings = State(initialValue: PrivacySettings())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                    VStack(spacing: 24) {
                        Spacer()
                            .frame(height: 20)

                        // Profile info
                        profileSection

                        // Privacy settings
                        privacySection

                        // Account actions
                        accountSection

                        Spacer()
                            .frame(height: 40)
                    }
                    .padding(.horizontal, 24)
                }
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.05, blue: 0.1),
                        Color(red: 0.1, green: 0.05, blue: 0.15)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
            .navigationTitle("Social Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
            .onAppear {
                // Load privacy settings from profile
                if let profile = authStateManager.currentUserProfile {
                    privacySettings = profile.privacySettings
                }
            }
            .sheet(isPresented: $showFriendsList) {
                FriendsListView(friendsService: friendsService)
            }
            .alert("Sign Out", isPresented: $showSignOutAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Sign Out", role: .destructive) {
                    authStateManager.signOut()
                    dismiss()
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
            .alert("Restore from Backup?", isPresented: $showRestoreConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Restore", role: .none) {
                    Task { await restoreFromBackup() }
                }
            } message: {
                Text("This will download your backed-up data from the cloud and merge it with your local data. Existing entries will not be overwritten.")
            }
        }
    }

    // MARK: - Profile Section
    private var profileSection: some View {
        VStack(spacing: 16) {
            if let profile = authStateManager.currentUserProfile {
                VStack(spacing: 12) {
                    Text(profile.effectiveDisplayName)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)

                    Text("@\(profile.username)")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))

                    HStack(spacing: 24) {
                        VStack(spacing: 4) {
                            Text("\(profile.friendCount)")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.white)

                            Text("Friends")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.6))
                        }

                        Divider()
                            .frame(height: 40)
                            .background(Color.white.opacity(0.3))

                        VStack(spacing: 4) {
                            Text(profile.friendCode)
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.white)

                            Text("Friend Code")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.6))
                        }
                    }
                    .padding(.top, 8)
                }
            }
        }
        .padding(24)
        .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 10)
    }

    // MARK: - Privacy Section
    private var privacySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "lock.shield.fill")
                    .foregroundColor(Color(red: 0.60, green: 0.84, blue: 0.56))

                Text("Privacy")
                    .font(.headline)
                    .foregroundColor(.white)

                Spacer()
            }

            VStack(spacing: 0) {
                PrivacyToggleRow(
                    icon: "chart.bar.fill",
                    title: "Share Daily Ratings",
                    subtitle: "Let friends see your daily mood ratings",
                    isOn: $privacySettings.shareRatings
                )

                Divider()
                    .background(Color.white.opacity(0.1))
                    .padding(.horizontal)

                PrivacyToggleRow(
                    icon: "calendar",
                    title: "Share Weekly Summary",
                    subtitle: "Show your 7-day wellness trend",
                    isOn: $privacySettings.shareWeeklySummary
                )

                Divider()
                    .background(Color.white.opacity(0.1))
                    .padding(.horizontal)

                PrivacyToggleRow(
                    icon: "text.bubble.fill",
                    title: "Share Status Messages",
                    subtitle: "Display your custom status to friends",
                    isOn: $privacySettings.shareStatus
                )
            }

            // Save button
            if privacySettings != authStateManager.currentUserProfile?.privacySettings {
                Button(action: savePrivacySettings) {
                    HStack {
                        if isUpdating {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Spacer()
                            Text("Save Changes")
                                .font(.headline)
                                .foregroundColor(.white)
                            Spacer()
                        }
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
                .disabled(isUpdating)
            }
        }
        .padding(24)
        .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 10)
    }

    // MARK: - Account Section
    private var accountSection: some View {
        VStack(spacing: 12) {
            // Manage friends button
            Button(action: {
                showFriendsList = true
            }) {
                HStack {
                    Image(systemName: "person.2.fill")
                        .foregroundColor(.blue)

                    Text("Manage Friends")
                        .font(.headline)
                        .foregroundColor(.white)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding()
                .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            // Backup data button
            Button(action: {
                Task {
                    await backupData()
                }
            }) {
                HStack {
                    Image(systemName: "icloud.and.arrow.up.fill")
                        .foregroundColor(Color(red: 0.60, green: 0.84, blue: 0.56))

                    Text("Backup Data")
                        .font(.headline)
                        .foregroundColor(.white)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding()
                .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            // Restore from backup button
            Button(action: {
                showRestoreConfirmation = true
            }) {
                HStack {
                    Image(systemName: "icloud.and.arrow.down.fill")
                        .foregroundColor(.blue)

                    Text("Restore from Backup")
                        .font(.headline)
                        .foregroundColor(.white)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding()
                .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            // Sign out button
            Button(action: {
                showSignOutAlert = true
            }) {
                HStack {
                    Image(systemName: "arrow.right.square.fill")
                        .foregroundColor(.red.opacity(0.8))

                    Text("Sign Out")
                        .font(.headline)
                        .foregroundColor(.red.opacity(0.9))

                    Spacer()
                }
                .padding()
                .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    // MARK: - Actions
    private func savePrivacySettings() {
        Task {
            await MainActor.run {
                isUpdating = true
            }

            do {
                try await socialDataService.updatePrivacySettings(privacySettings)

                // Update local profile
                await MainActor.run {
                    var updatedProfile = authStateManager.currentUserProfile
                    updatedProfile?.privacySettings = privacySettings
                    if let profile = updatedProfile {
                        authStateManager.updateProfile(profile)
                    }
                    isUpdating = false
                }
            } catch {
                print("Error updating privacy settings: \(error.localizedDescription)")
                await MainActor.run {
                    isUpdating = false
                }
            }
        }
    }

    private func backupData() async {
        print("🔄 Starting backup of local data to cloud...")

        // Get all local entries from DataManager
        let allEntries = DataManager.shared.getAllEntries()

        guard !allEntries.isEmpty else {
            print("⚠️ No local data to backup")
            return
        }

        print("📦 Found \(allEntries.count) entries to backup")

        // Convert and upload each entry
        for (date, entry) in allEntries {
            // Create summary from entry with full wellness data
            let summary = DailySummary(
                date: date,
                rating: entry.rating,
                weekRatings: DataManager.shared.getLast7DaysRatings(),
                statusMessage: authStateManager.currentUserProfile?.statusMessage ?? "",
                lastUpdated: Date(),
                waterGlasses: entry.tracking.waterGlasses,
                sleepHours: entry.tracking.sleepHours,
                exerciseMinutes: entry.tracking.exerciseMinutes,
                mealsCount: entry.tracking.mealsCount,
                notes: entry.tracking.notes.isEmpty ? nil : entry.tracking.notes
            )

            do {
                // Upload to Firestore
                try await socialDataService.uploadDailySummary(summary)
                let iso = ISO8601DateFormatter()
                print("✅ Backed up entry for \(iso.string(from: date))")
            } catch {
                print("❌ Failed to backup entry: \(error.localizedDescription)")
            }
        }

        print("🎉 Backup completed!")
    }

    private func restoreFromBackup() async {
        print("🔄 Starting restore from backup...")

        await MainActor.run {
            isRestoring = true
        }

        do {
            // Download backed-up summaries
            let summaries = try await socialDataService.downloadBackedUpSummaries()

            // Import into DataManager
            await MainActor.run {
                DataManager.shared.importFromBackup(summaries)
                isRestoring = false
            }

            print("🎉 Restore completed successfully!")
        } catch {
            print("❌ Error restoring from backup: \(error.localizedDescription)")
            await MainActor.run {
                isRestoring = false
            }
        }
    }
}

// MARK: - Privacy Toggle Row
struct PrivacyToggleRow: View {
    let icon: String
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(Color(red: 0.60, green: 0.84, blue: 0.56))
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)

                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 4)
    }
}
