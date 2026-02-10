# Remaining Features Implementation Plan

## Overview
This document outlines the implementation plan for three advanced features that require more extensive development:

1. **Emoji + Text Status (Discord-style)**
2. **Profile Pictures**
3. **Status Change Notifications**

---

## Feature 1: Emoji + Text Status (Discord-style)

### Current State
- Status is plain text only
- Stored in UserProfile as `statusMessage: String`
- Limited to text-based updates

### Proposed Enhancement
**Discord-like status with:**
- 🎮 Emoji selector
- Text message (optional)
- Character limit (e.g., 128 characters)

### Implementation Steps

#### 1. Update Data Model (`SocialModels.swift`)

```swift
struct UserProfile: Codable, Identifiable {
    var uid: String
    var username: String
    var displayName: String
    var friendCode: String
    var statusEmoji: String?       // NEW: Optional emoji
    var statusMessage: String      // Keep existing text
    var privacySettings: PrivacySettings
    var friendCount: Int
    var createdAt: Date
    var lastActive: Date
}
```

#### 2. Update Firebase Structure

**Firestore document update:**
```javascript
/users/{userId}
  - statusEmoji: "🎮" (optional)
  - statusMessage: "Playing games"
  - lastStatusUpdate: Date
```

#### 3. Create Status Editor View

**File:** `StatusEditorView.swift`

```swift
struct StatusEditorView: View {
    @Binding var emoji: String
    @Binding var message: String
    @Environment(\.dismiss) var dismiss
    @State private var showEmojiPicker = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Emoji selector
                Button(action: { showEmojiPicker = true }) {
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .frame(width: 80, height: 80)

                        Text(emoji.isEmpty ? "+" : emoji)
                            .font(.system(size: 40))
                    }
                }

                // Message text field
                VStack(alignment: .leading) {
                    Text("Status Message")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    TextField("What are you up to?", text: $message)
                        .textFieldStyle(.roundedBorder)
                        .submitLabel(.done)

                    Text("\(message.count)/128")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)

                // Quick emoji suggestions
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(["🎮", "💤", "🎵", "📚", "☕️", "💪", "🧘", "🎨"], id: \.self) { quickEmoji in
                            Button(quickEmoji) {
                                emoji = quickEmoji
                            }
                            .font(.system(size: 32))
                            .padding(8)
                            .background(emoji == quickEmoji ? Color.blue.opacity(0.2) : Color.clear)
                            .cornerRadius(8)
                        }
                    }
                    .padding(.horizontal)
                }

                Spacer()
            }
            .navigationTitle("Set Status")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { dismiss() }
                }
            }
        }
    }
}
```

#### 4. Update Status Display

In `SocialView.swift` and `FriendRow.swift`, update status display:

```swift
HStack {
    if let emoji = profile.statusEmoji, !emoji.isEmpty {
        Text(emoji)
            .font(.title2)
    }

    Text(profile.statusMessage.isEmpty ? "No status" : profile.statusMessage)
        .font(.subheadline)
        .foregroundColor(.white.opacity(0.7))
}
```

#### 5. Update AuthenticationService

```swift
func createUserProfile(uid: String, username: String, displayName: String) async throws {
    let profile = UserProfile(
        uid: uid,
        username: username,
        displayName: displayName,
        friendCode: generateFriendCode(),
        statusEmoji: nil,        // NEW
        statusMessage: "",
        // ... rest of fields
    )
    // Save to Firestore
}
```

#### 6. Update SocialDataService

```swift
func updateStatus(emoji: String?, message: String) async throws {
    var updateData: [String: Any] = [
        "statusMessage": message,
        "lastActive": Date()
    ]

    if let emoji = emoji {
        updateData["statusEmoji"] = emoji
    }

    try await db.collection("users")
        .document(currentUserId)
        .updateData(updateData)
}
```

---

## Feature 2: Profile Pictures

### Current State
- No profile pictures
- Users identified by username/display name only

### Proposed Enhancement
- Upload profile picture (max 512KB)
- Stored in Firebase Storage
- URL saved in UserProfile
- Display in friends list, feed, settings

### Implementation Steps

#### 1. Add Firebase Storage

**In Firebase Console:**
1. Enable Firebase Storage
2. Set storage rules:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /profilePictures/{userId}/{fileName} {
      allow read: if true;
      allow write: if request.auth != null
                   && request.auth.uid == userId
                   && request.resource.size < 512 * 1024  // 512KB max
                   && request.resource.contentType.matches('image/.*');
    }
  }
}
```

#### 2. Update Data Model

```swift
struct UserProfile: Codable, Identifiable {
    var uid: String
    var username: String
    var displayName: String
    var friendCode: String
    var statusEmoji: String?
    var statusMessage: String
    var profilePictureURL: String?  // NEW
    var privacySettings: PrivacySettings
    var friendCount: Int
    var createdAt: Date
    var lastActive: Date
}
```

#### 3. Add Firebase Storage Dependency

**In Xcode:**
1. File → Add Package Dependencies
2. Add `FirebaseStorage` to target

**In code:**
```swift
import FirebaseStorage
```

#### 4. Create Profile Picture Upload Service

**File:** `ProfilePictureService.swift`

```swift
import FirebaseStorage
import UIKit

class ProfilePictureService {
    private let storage = Storage.storage()

    func uploadProfilePicture(userId: String, image: UIImage) async throws -> String {
        // Compress image
        guard let imageData = image.jpegData(compressionQuality: 0.7),
              imageData.count < 512_000 else { // 512KB limit
            throw ProfilePictureError.imageTooLarge
        }

        // Create storage reference
        let storageRef = storage.reference()
            .child("profilePictures")
            .child(userId)
            .child("profile.jpg")

        // Upload
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"

        _ = try await storageRef.putDataAsync(imageData, metadata: metadata)

        // Get download URL
        let downloadURL = try await storageRef.downloadURL()

        // Update Firestore profile
        try await Firestore.firestore()
            .collection("users")
            .document(userId)
            .updateData(["profilePictureURL": downloadURL.absoluteString])

        return downloadURL.absoluteString
    }

    func deleteProfilePicture(userId: String) async throws {
        let storageRef = storage.reference()
            .child("profilePictures")
            .child(userId)
            .child("profile.jpg")

        try await storageRef.delete()

        // Update Firestore
        try await Firestore.firestore()
            .collection("users")
            .document(userId)
            .updateData(["profilePictureURL": FieldValue.delete()])
    }
}

enum ProfilePictureError: LocalizedError {
    case imageTooLarge

    var errorDescription: String? {
        switch self {
        case .imageTooLarge:
            return "Image must be less than 512KB"
        }
    }
}
```

#### 5. Create Profile Picture View

**File:** `ProfilePictureView.swift`

```swift
import SwiftUI

struct ProfilePictureView: View {
    let url: String?
    let size: CGFloat

    var body: some View {
        Group {
            if let url = url, let imageURL = URL(string: url) {
                AsyncImage(url: imageURL) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        defaultAvatar
                    @unknown default:
                        defaultAvatar
                    }
                }
            } else {
                defaultAvatar
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    private var defaultAvatar: some View {
        ZStack {
            Circle()
                .fill(.ultraThinMaterial)

            Image(systemName: "person.fill")
                .font(.system(size: size * 0.5))
                .foregroundColor(.white.opacity(0.6))
        }
    }
}
```

#### 6. Add Image Picker

**File:** `ImagePicker.swift`

```swift
import SwiftUI
import PhotosUI

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1

        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)

            guard let provider = results.first?.itemProvider else { return }

            if provider.canLoadObject(ofClass: UIImage.self) {
                provider.loadObject(ofClass: UIImage.self) { image, _ in
                    DispatchQueue.main.async {
                        self.parent.image = image as? UIImage
                    }
                }
            }
        }
    }
}
```

#### 7. Update UI to Show Profile Pictures

**In SocialSettingsView.swift:**
```swift
// Add at top of profile section
ProfilePictureView(url: profile.profilePictureURL, size: 80)
    .onTapGesture {
        showImagePicker = true
    }
```

**In FriendRow.swift:**
```swift
HStack {
    ProfilePictureView(url: friend.profilePictureURL, size: 40)

    VStack(alignment: .leading) {
        // ... name and username
    }
}
```

---

## Feature 3: Status Change Notifications

### Current State
- No notifications when friends update status
- Status changes are only visible when manually refreshing

### Proposed Enhancement
- Real-time notifications when friend changes status
- Push notifications (optional, requires user permission)
- In-app notification badge

### Implementation Steps

#### 1. Enable Firestore Listeners for Status Changes

**Update FriendsService.swift:**

```swift
class FriendsService: ObservableObject {
    @Published var recentStatusUpdates: [StatusUpdate] = []

    private var statusListeners: [String: ListenerRegistration] = [:]

    func listenToFriendStatusChanges() {
        guard !friends.isEmpty else { return }

        for friend in friends {
            let listener = db.collection("users")
                .document(friend.uid)
                .addSnapshotListener { [weak self] snapshot, error in
                    guard let self = self,
                          let data = snapshot?.data(),
                          let profile = try? snapshot?.data(as: UserProfile.self) else {
                        return
                    }

                    // Detect status change
                    if let lastUpdate = data["lastStatusUpdate"] as? Timestamp,
                       Date().timeIntervalSince(lastUpdate.dateValue()) < 60 {
                        // Status changed in last 60 seconds
                        let update = StatusUpdate(
                            friendId: friend.uid,
                            friendName: profile.effectiveDisplayName,
                            emoji: profile.statusEmoji,
                            message: profile.statusMessage,
                            timestamp: Date()
                        )

                        DispatchQueue.main.async {
                            self.recentStatusUpdates.append(update)
                            self.showStatusNotification(update)
                        }
                    }
                }

            statusListeners[friend.uid] = listener
        }
    }

    private func showStatusNotification(_ update: StatusUpdate) {
        // In-app notification
        let content = UNMutableNotificationContent()
        content.title = "\(update.friendName) updated their status"

        if let emoji = update.emoji {
            content.body = "\(emoji) \(update.message)"
        } else {
            content.body = update.message
        }

        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil // Immediate
        )

        UNUserNotificationCenter.current().add(request)
    }

    deinit {
        statusListeners.values.forEach { $0.remove() }
    }
}

struct StatusUpdate: Identifiable {
    let id = UUID()
    let friendId: String
    let friendName: String
    let emoji: String?
    let message: String
    let timestamp: Date
}
```

#### 2. Add Status Update Timestamp

**Update SocialDataService.swift:**

```swift
func updateStatusMessage(_ message: String, emoji: String? = nil) async throws {
    var updateData: [String: Any] = [
        "statusMessage": message,
        "lastActive": Date(),
        "lastStatusUpdate": Date()  // NEW - track when status changed
    ]

    if let emoji = emoji {
        updateData["statusEmoji"] = emoji
    }

    try await db.collection("users")
        .document(currentUserId)
        .updateData(updateData)

    // Re-share today's summary with new status
    try await shareTodaysSummary()
}
```

#### 3. Display Recent Status Updates

**In SocialView.swift:**

```swift
// Add after status card
if !friendsService.recentStatusUpdates.isEmpty {
    VStack(alignment: .leading, spacing: 12) {
        Text("Recent Updates")
            .font(.headline)
            .foregroundColor(.white)

        ForEach(friendsService.recentStatusUpdates.prefix(3)) { update in
            HStack {
                if let emoji = update.emoji {
                    Text(emoji)
                        .font(.title3)
                }

                VStack(alignment: .leading) {
                    Text(update.friendName)
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Text(update.message)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                }

                Spacer()

                Text(timeAgo(from: update.timestamp))
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.5))
            }
            .padding(12)
            .background(.ultraThinMaterial.opacity(0.5))
            .cornerRadius(12)
        }
    }
    .padding()
    .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
    .cornerRadius(16)
    .padding(.horizontal)
}
```

---

## Summary

### ✅ Completed Today:
1. **Social data preloading** - No more 1-second delay on social tab
2. **Data import tool** - Import tab-separated rating data
3. **Calendar years** - Already supports 2025-2027 (and beyond!)

### 📋 Remaining Features:

| Feature | Complexity | Estimated Time |
|---------|-----------|----------------|
| Emoji + Text Status | Medium | 2-3 hours |
| Profile Pictures | High | 4-6 hours |
| Status Change Notifications | Medium-High | 3-4 hours |

### Implementation Priority:

1. **Emoji Status** (quick win, improves UX significantly)
2. **Profile Pictures** (visual enhancement, requires Storage setup)
3. **Status Notifications** (nice-to-have, requires careful implementation)

### Next Steps:

Would you like me to implement any of these features now? I can start with the emoji status since it's the quickest and adds immediate value!
