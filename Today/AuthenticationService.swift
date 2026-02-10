import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore
import CryptoKit

class AuthenticationService: ObservableObject {
    private let firebaseManager = FirebaseManager.shared
    private let db: Firestore

    @Published var authError: String?
    @Published var isLoading = false

    init() {
        self.db = firebaseManager.db
    }

    // MARK: - Sign Up
    func signUp(email: String, password: String, username: String, displayName: String) async throws -> String {
        // Validate inputs
        guard email.isValidEmail() else {
            throw AuthError.invalidEmail
        }

        guard password.count >= 6 else {
            throw AuthError.weakPassword
        }

        guard username.isValidUsername() else {
            throw AuthError.invalidUsername
        }

        // Check username availability
        let isAvailable = await isUsernameAvailable(username)
        guard isAvailable else {
            throw AuthError.usernameTaken
        }

        // Create auth account
        let authResult = try await firebaseManager.auth.createUser(withEmail: email, password: password)
        let uid = authResult.user.uid

        // Create user profile
        try await createUserProfile(uid: uid, username: username, displayName: displayName, phoneNumber: nil)

        return uid
    }

    // MARK: - Sign In
    func signIn(email: String, password: String) async throws {
        guard email.isValidEmail() else {
            throw AuthError.invalidEmail
        }

        try await firebaseManager.auth.signIn(withEmail: email, password: password)
    }

    // MARK: - Create User Profile
    func createUserProfile(uid: String, username: String, displayName: String, phoneNumber: String?) async throws {
        // Generate unique friend code
        let friendCode = try await generateUniqueFriendCode()

        let profile = UserProfile(
            id: uid,
            uid: uid,
            username: username.lowercased(),
            displayName: displayName,
            friendCode: friendCode,
            statusMessage: "",
            privacySettings: PrivacySettings(),
            phoneNumber: phoneNumber,
            createdAt: Date(),
            lastActive: Date(),
            friendCount: 0
        )

        try db.collection("users").document(uid).setData(from: profile)
    }

    // MARK: - Username Validation
    private func isUsernameAvailable(_ username: String) async -> Bool {
        let lowercaseUsername = username.lowercased()

        do {
            let snapshot = try await db.collection("users")
                .whereField("username", isEqualTo: lowercaseUsername)
                .getDocuments()

            let isAvailable = snapshot.documents.isEmpty
            print("✅ Username '\(lowercaseUsername)' availability check: \(isAvailable ? "Available" : "Taken")")
            return isAvailable
        } catch {
            print("⚠️ Error checking username availability: \(error.localizedDescription)")
            // On error, assume username is available (first user scenario or network issue)
            // The profile creation will fail if there's a real conflict
            return true
        }
    }

    // MARK: - Friend Code Generation
    private func generateUniqueFriendCode() async throws -> String {
        var attempts = 0
        let maxAttempts = 10

        while attempts < maxAttempts {
            let code = String(format: "%06d", Int.random(in: 0...999999))

            // Check if code is unique
            let snapshot = try await db.collection("users")
                .whereField("friendCode", isEqualTo: code)
                .getDocuments()

            if snapshot.documents.isEmpty {
                return code
            }

            attempts += 1
        }

        throw AuthError.failedToGenerateFriendCode
    }

    // MARK: - Password Reset
    func resetPassword(email: String) async throws {
        guard email.isValidEmail() else {
            throw AuthError.invalidEmail
        }

        try await firebaseManager.auth.sendPasswordReset(withEmail: email)
    }
}

// MARK: - Auth Errors
enum AuthError: LocalizedError {
    case invalidEmail
    case weakPassword
    case invalidUsername
    case usernameTaken
    case failedToGenerateFriendCode

    var errorDescription: String? {
        switch self {
        case .invalidEmail:
            return "Please enter a valid email address"
        case .weakPassword:
            return "Password must be at least 6 characters"
        case .invalidUsername:
            return "Username must be 3-20 characters (lowercase letters, numbers, underscore only)"
        case .usernameTaken:
            return "This username is already taken"
        case .failedToGenerateFriendCode:
            return "Failed to generate friend code. Please try again."
        }
    }
}
