import SwiftUI
import FirebaseAuth

struct ProfileSetupView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authStateManager: AuthStateManager
    @StateObject private var authService = AuthenticationService()

    @State private var username = ""
    @State private var displayName = ""
    @State private var isLoading = false
    @State private var showError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                    VStack(spacing: 32) {
                        Spacer()
                            .frame(height: 40)

                        // Title
                        VStack(spacing: 12) {
                            Text("Complete Your Profile")
                                .font(.custom("BebasNeue-Regular", size: 42))
                                .foregroundColor(.white)

                            Text("Choose a username to get started")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.7))
                        }

                        // Form card
                        VStack(spacing: 24) {
                            // Username field
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Username")
                                    .font(.headline)
                                    .foregroundColor(.white)

                                TextField("", text: $username)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .padding()
                                    .background(Color.white.opacity(0.1))
                                    .cornerRadius(12)
                                    .foregroundColor(.white)

                                Text("3-20 characters • lowercase • letters, numbers, underscore")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.5))
                            }

                            // Display name field
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Display Name")
                                    .font(.headline)
                                    .foregroundColor(.white)

                                TextField("", text: $displayName)
                                    .autocorrectionDisabled()
                                    .padding()
                                    .background(Color.white.opacity(0.1))
                                    .cornerRadius(12)
                                    .foregroundColor(.white)

                                Text("This is how friends will see your name")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.5))
                            }

                            // Privacy info
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 12) {
                                    Image(systemName: "lock.shield.fill")
                                        .foregroundColor(Color(red: 0.60, green: 0.84, blue: 0.56))

                                    Text("Privacy First")
                                        .font(.headline)
                                        .foregroundColor(.white)

                                    Spacer()
                                }

                                Text("You control what you share with friends. You can change your privacy settings anytime.")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.7))
                            }
                            .padding()
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)

                            // Create profile button
                            Button(action: handleCreateProfile) {
                                HStack {
                                    if isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    } else {
                                        Spacer()
                                        Text("Create Profile")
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
                            .disabled(isLoading || username.isEmpty)
                            .opacity(username.isEmpty ? 0.5 : 1.0)
                        }
                        .padding(24)
                        .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 10)
                        .padding(.horizontal, 24)

                        Spacer()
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
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        // Sign out if they cancel profile setup
                        authStateManager.signOut()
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

    // MARK: - Actions
    private func handleCreateProfile() {
        guard let uid = FirebaseManager.shared.currentUser?.uid else { return }

        Task {
            await MainActor.run {
                isLoading = true
            }

            do {
                try await authService.createUserProfile(
                    uid: uid,
                    username: username.lowercased(),
                    displayName: displayName.isEmpty ? username : displayName,
                    phoneNumber: nil
                )

                // Profile will be loaded automatically by AuthStateManager
                await MainActor.run {
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                    isLoading = false
                }
            }
        }
    }
}
