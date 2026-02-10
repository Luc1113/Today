import SwiftUI
import Combine
import FirebaseAuth
import FirebaseFirestore

/// Manages authentication state for the app
class AuthStateManager: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUserProfile: UserProfile?
    @Published var isLoading = true

    private var authStateListener: AuthStateDidChangeListenerHandle?
    private let firebaseManager = FirebaseManager.shared
    private let db: Firestore

    init() {
        self.db = firebaseManager.db
        setupAuthListener()
    }

    private func setupAuthListener() {
        authStateListener = firebaseManager.auth.addStateDidChangeListener { [weak self] auth, user in
            guard let self = self else { return }

            Task { @MainActor in
                if let user = user {
                    print("🔵 Auth state changed: User signed in (uid: \(user.uid))")
                    await self.loadUserProfile(uid: user.uid)
                } else {
                    print("🔵 Auth state changed: User signed out")
                    self.isAuthenticated = false
                    self.currentUserProfile = nil
                    self.isLoading = false
                }
            }
        }
    }

    // MARK: - Profile Loading
    private func loadUserProfile(uid: String) async {
        print("🔍 Loading user profile for uid: \(uid)")
        do {
            let document = try await db.collection("users").document(uid).getDocument()

            if document.exists {
                print("✅ Profile found in Firestore")
                let profile = try document.data(as: UserProfile.self)
                await MainActor.run {
                    print("✅ Setting authenticated state with profile: @\(profile.username)")
                    self.currentUserProfile = profile
                    self.isAuthenticated = true
                    self.isLoading = false
                }
            } else {
                // User exists in Auth but not in Firestore - needs profile setup
                print("⚠️ User authenticated but no profile found in Firestore")
                await MainActor.run {
                    self.isAuthenticated = true
                    self.currentUserProfile = nil // Signal that profile setup is needed
                    self.isLoading = false
                }
            }
        } catch {
            print("❌ Error loading user profile: \(error.localizedDescription)")
            await MainActor.run {
                self.isLoading = false
            }
        }
    }

    // MARK: - Auth Actions
    func signOut() {
        do {
            try firebaseManager.signOut()
            isAuthenticated = false
            currentUserProfile = nil
        } catch {
            print("Error signing out: \(error.localizedDescription)")
        }
    }

    func setAuthenticated(with profile: UserProfile) {
        currentUserProfile = profile
        isAuthenticated = true
    }

    // MARK: - Profile Updates
    func updateProfile(_ profile: UserProfile) {
        currentUserProfile = profile
    }

    func updateStatusMessage(_ message: String) async {
        guard let userId = currentUserProfile?.uid else { return }

        do {
            try await db.collection("users").document(userId).updateData([
                "statusMessage": message,
                "lastActive": Date()
            ])

            await MainActor.run {
                self.currentUserProfile?.statusMessage = message
            }
        } catch {
            print("Error updating status: \(error.localizedDescription)")
        }
    }

    deinit {
        if let listener = authStateListener {
            firebaseManager.auth.removeStateDidChangeListener(listener)
        }
    }
}
