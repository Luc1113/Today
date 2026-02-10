import Foundation
import Combine
import Firebase
import FirebaseAuth
import FirebaseFirestore

/// Central Firebase configuration and management
class FirebaseManager: ObservableObject {
    static let shared = FirebaseManager()

    let auth: Auth
    let db: Firestore

    @Published var currentUser: User?
    @Published var isAuthenticated = false

    private init() {
        // Configure Firebase
        FirebaseApp.configure()

        self.auth = Auth.auth()
        self.db = Firestore.firestore()

        // Enable offline persistence
        let settings = FirestoreSettings()
        settings.isPersistenceEnabled = true
        settings.cacheSizeBytes = FirestoreCacheSizeUnlimited
        db.settings = settings

        // Listen for auth state changes
        auth.addStateDidChangeListener { [weak self] _, user in
            DispatchQueue.main.async {
                self?.currentUser = user
                self?.isAuthenticated = user != nil
            }
        }

        print("✅ FirebaseManager: Firebase initialized successfully")
    }

    func signOut() throws {
        try auth.signOut()
    }
}
