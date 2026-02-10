import SwiftUI

struct AddFriendsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authStateManager: AuthStateManager
    @StateObject private var friendsService: FriendsService

    @State private var selectedTab = 0
    @State private var searchQuery = ""
    @State private var friendCodeInput = ""
    @State private var searchResults: [UserProfile] = []
    @State private var isSearching = false
    @State private var showError = false
    @State private var errorMessage = ""

    init(friendsService: FriendsService) {
        _friendsService = StateObject(wrappedValue: friendsService)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Segmented control
                Picker("Method", selection: $selectedTab) {
                    Text("Search").tag(0)
                    Text("Friend Code").tag(1)
                }
                .pickerStyle(.segmented)
                .padding()

                // Content based on selected tab
                Group {
                    switch selectedTab {
                    case 0: usernameSearchView
                    case 1: friendCodeView
                    default: EmptyView()
                    }
                }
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
            .navigationTitle("Add Friends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    // MARK: - Username Search View
    private var usernameSearchView: some View {
        VStack(spacing: 16) {
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.white.opacity(0.6))

                TextField("Search username...", text: $searchQuery)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundColor(.white)
                    .onChange(of: searchQuery) { _, newValue in
                        if newValue.count >= 3 {
                            Task {
                                await performSearch()
                            }
                        } else {
                            searchResults = []
                        }
                    }

                if !searchQuery.isEmpty {
                    Button(action: {
                        searchQuery = ""
                        searchResults = []
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.white.opacity(0.6))
                    }
                }
            }
            .padding()
            .background(Color.white.opacity(0.1))
            .cornerRadius(12)
            .padding(.horizontal)

            // Search results
            ScrollView {
                LazyVStack(spacing: 12) {
                    if isSearching {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .padding()
                    } else if searchResults.isEmpty && searchQuery.count >= 3 {
                        VStack(spacing: 12) {
                            Image(systemName: "person.slash")
                                .font(.largeTitle)
                                .foregroundColor(.white.opacity(0.3))

                            Text("No users found")
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .padding(.top, 60)
                    } else {
                        ForEach(searchResults) { user in
                            UserSearchRow(user: user) {
                                Task {
                                    await sendFriendRequest(to: user.uid)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }

            Spacer()
        }
    }

    // MARK: - Friend Code View
    private var friendCodeView: some View {
        ScrollView {
            VStack(spacing: 32) {
                Spacer()
                    .frame(height: 20)

                // Your friend code
                VStack(spacing: 16) {
                    Text("Your Friend Code")
                        .font(.headline)
                        .foregroundColor(.white)

                    if let friendCode = authStateManager.currentUserProfile?.friendCode {
                        HStack(spacing: 16) {
                            Text(friendCode)
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .tracking(4)

                            Button(action: {
                                UIPasteboard.general.string = friendCode
                            }) {
                                Image(systemName: "doc.on.doc.fill")
                                    .font(.title3)
                                    .foregroundColor(.white.opacity(0.8))
                            }
                        }
                        .padding()
                        .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                        .cornerRadius(16)
                    }

                    Text("Share this code with friends")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding(24)
                .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 10)
                .padding(.horizontal, 24)

                // Enter friend code
                VStack(spacing: 16) {
                    Text("Enter Friend Code")
                        .font(.headline)
                        .foregroundColor(.white)

                    HStack {
                        TextField("000000", text: $friendCodeInput)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.center)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(height: 56)
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(12)
                            .onChange(of: friendCodeInput) { _, newValue in
                                // Limit to 6 digits
                                if newValue.count > 6 {
                                    friendCodeInput = String(newValue.prefix(6))
                                }
                            }
                    }

                    Button(action: {
                        Task {
                            await searchByFriendCode()
                        }
                    }) {
                        HStack {
                            Spacer()
                            Text("Add Friend")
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
                    .disabled(friendCodeInput.count != 6)
                    .opacity(friendCodeInput.count == 6 ? 1.0 : 0.5)
                }
                .padding(24)
                .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 10)
                .padding(.horizontal, 24)

                Spacer()
            }
        }
    }

    // MARK: - Actions
    private func performSearch() async {
        guard searchQuery.count >= 3 else { return }

        await MainActor.run {
            isSearching = true
        }

        do {
            let results = try await friendsService.searchUsersByUsername(searchQuery)
            await MainActor.run {
                self.searchResults = results
                self.isSearching = false
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                showError = true
                isSearching = false
            }
        }
    }

    private func searchByFriendCode() async {
        do {
            if let user = try await friendsService.searchUserByFriendCode(friendCodeInput) {
                await sendFriendRequest(to: user.uid)
                friendCodeInput = ""
            } else {
                await MainActor.run {
                    errorMessage = "Friend code not found"
                    showError = true
                }
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
    }

    private func sendFriendRequest(to userId: String) async {
        do {
            try await friendsService.sendFriendRequest(to: userId)
            await MainActor.run {
                errorMessage = "Friend request sent!"
                showError = true
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
    }
}

// MARK: - User Search Row
struct UserSearchRow: View {
    let user: UserProfile
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(user.effectiveDisplayName)
                    .font(.headline)
                    .foregroundColor(.white)

                Text("@\(user.username)")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }

            Spacer()

            Button(action: onAdd) {
                Image(systemName: "person.badge.plus")
                    .font(.title3)
                    .foregroundColor(.white)
                    .padding(8)
                    .background(Color(red: 0.60, green: 0.84, blue: 0.56))
                    .clipShape(Circle())
            }
        }
        .padding()
        .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
