# Push Notifications Strategy for Today App

## Overview
This guide explains how to send custom push notifications to all users of the Today wellness app using Firebase Cloud Messaging (FCM).

---

## Prerequisites

1. **Firebase Project**: Your app already has Firebase configured
2. **APNs Certificate**: Apple Push Notification service certificate must be configured in Firebase Console
3. **Firebase Admin SDK**: For sending notifications from a server/script

---

## Implementation Steps

### Step 1: Add Push Notification Capabilities to the App

**In Xcode:**
1. Select the Today target
2. Go to "Signing & Capabilities"
3. Click "+ Capability"
4. Add "Push Notifications"
5. Add "Background Modes" and check "Remote notifications"

### Step 2: Configure APNs in Firebase Console

1. Go to Firebase Console → Project Settings → Cloud Messaging
2. Under "Apple app configuration", upload your APNs Authentication Key or Certificate
   - **APNs Authentication Key** (Recommended):
     - Go to Apple Developer → Certificates, Identifiers & Profiles → Keys
     - Create a new key with Apple Push Notifications service (APNs)
     - Download the .p8 file
     - Upload to Firebase with your Key ID and Team ID

### Step 3: Update the App to Request Notification Permission

Add to `TodayApp.swift`:

```swift
import UserNotifications
import FirebaseMessaging

@main
struct TodayApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var authStateManager = AuthStateManager()

    init() {
        _ = FirebaseManager.shared
        requestNotificationPermissions()
        scheduleDailyReminders()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authStateManager)
                .preferredColorScheme(.dark)
        }
    }
}

// Add AppDelegate for FCM
class AppDelegate: NSObject, UIApplicationDelegate, MessagingDelegate {
    func application(_ application: UIApplication,
                    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {

        // Set FCM messaging delegate
        Messaging.messaging().delegate = self

        // Register for remote notifications
        UNUserNotificationCenter.current().delegate = self

        let authOptions: UNAuthorizationOptions = [.alert, .badge, .sound]
        UNUserNotificationCenter.current().requestAuthorization(
            options: authOptions,
            completionHandler: { granted, error in
                if granted {
                    print("✅ Notification permission granted")
                } else {
                    print("⚠️ Notification permission denied")
                }
            }
        )

        application.registerForRemoteNotifications()

        return true
    }

    // Handle FCM token
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        print("📱 FCM Token: \(fcmToken ?? "N/A")")

        // IMPORTANT: Send this token to your Firestore database
        if let token = fcmToken, let userId = Auth.auth().currentUser?.uid {
            let db = Firestore.firestore()
            db.collection("users").document(userId).updateData([
                "fcmToken": token,
                "lastTokenUpdate": Date()
            ]) { error in
                if let error = error {
                    print("❌ Error saving FCM token: \(error)")
                } else {
                    print("✅ FCM token saved to Firestore")
                }
            }
        }
    }
}

// Handle notifications when app is in foreground
extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                               willPresent notification: UNNotification,
                               withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([[.banner, .sound]])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                               didReceive response: UNNotificationResponse,
                               withCompletionHandler completionHandler: @escaping () -> Void) {
        // Handle notification tap
        print("User tapped notification: \(response.notification.request.content.userInfo)")
        completionHandler()
    }
}
```

### Step 4: Update Firebase Security Rules

Add to your Firestore security rules to allow storing FCM tokens:

```javascript
match /users/{userId} {
  allow read: if true; // Public read for username discovery
  allow write: if request.auth != null && request.auth.uid == userId;

  // Allow user to update their own FCM token
  allow update: if request.auth != null
                && request.auth.uid == userId
                && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['fcmToken', 'lastTokenUpdate']);
}
```

---

## Sending Custom Notifications to All Users

### Option 1: Using Firebase Console (Manual, Best for One-Off Messages)

1. Go to Firebase Console → Cloud Messaging
2. Click "Send your first message"
3. Enter notification title and text
4. Click "Send test message" or "Review" → "Publish"
5. Under "Target":
   - Select "User segment"
   - Choose "All users" or custom segments
6. Schedule or send immediately

**Example:**
- **Title**: "New Feature Available!"
- **Body**: "Check out the new Vision Board feature in Today 🎯"
- **Image URL** (optional): Link to an image

### Option 2: Using Firebase Admin SDK (Programmatic, Best for Automated Messages)

**Set up a Node.js script** (or any backend language):

#### 1. Install Firebase Admin SDK

```bash
npm install firebase-admin
```

#### 2. Download Service Account Key

1. Go to Firebase Console → Project Settings → Service Accounts
2. Click "Generate new private key"
3. Save the JSON file securely (NEVER commit to git)

#### 3. Create Notification Script

`sendNotification.js`:

```javascript
const admin = require('firebase-admin');
const serviceAccount = require('./path-to-your-service-account.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();
const messaging = admin.messaging();

async function sendToAllUsers(title, body, data = {}) {
  try {
    // Get all user FCM tokens from Firestore
    const usersSnapshot = await db.collection('users')
      .where('fcmToken', '!=', null)
      .get();

    if (usersSnapshot.empty) {
      console.log('No users with FCM tokens found');
      return;
    }

    // Collect all tokens
    const tokens = [];
    usersSnapshot.forEach(doc => {
      const userData = doc.data();
      if (userData.fcmToken) {
        tokens.push(userData.fcmToken);
      }
    });

    console.log(`📱 Sending notification to ${tokens.length} users...`);

    // Firebase has a limit of 500 tokens per batch
    // Split into batches if necessary
    const batchSize = 500;
    for (let i = 0; i < tokens.length; i += batchSize) {
      const batch = tokens.slice(i, i + batchSize);

      const message = {
        notification: {
          title: title,
          body: body
        },
        data: data, // Custom data payload
        tokens: batch
      };

      const response = await messaging.sendMulticast(message);
      console.log(`✅ Batch ${Math.floor(i / batchSize) + 1}: ${response.successCount} succeeded, ${response.failureCount} failed`);

      // Handle failed tokens (optional: remove invalid tokens)
      if (response.failureCount > 0) {
        response.responses.forEach((resp, idx) => {
          if (!resp.success) {
            console.log(`❌ Failed to send to token ${batch[idx]}: ${resp.error}`);
            // Optionally remove invalid token from Firestore
          }
        });
      }
    }

    console.log('🎉 Notification sending complete!');
  } catch (error) {
    console.error('❌ Error sending notifications:', error);
  }
}

// Example usage
sendToAllUsers(
  'Daily Reminder 🌟',
  'Don't forget to rate your day and track your wellness!',
  {
    type: 'daily_reminder',
    action: 'open_dashboard'
  }
);
```

#### 4. Run the Script

```bash
node sendNotification.js
```

---

## Example Notification Use Cases

### 1. Daily Wellness Reminder
```javascript
sendToAllUsers(
  '✨ How was your day?',
  'Take a moment to reflect and rate your day in Today',
  { type: 'daily_reminder', screen: 'dashboard' }
);
```

### 2. New Feature Announcement
```javascript
sendToAllUsers(
  '🎉 New Feature: Social Tab!',
  'Connect with friends and see how they're doing',
  { type: 'announcement', screen: 'social' }
);
```

### 3. Weekly Check-in
```javascript
sendToAllUsers(
  '📊 Weekly Wellness Summary',
  'See how your week went and set goals for next week',
  { type: 'weekly_summary', screen: 'stats' }
);
```

### 4. Motivational Message
```javascript
sendToAllUsers(
  '💪 You're doing great!',
  'Keep up the great work tracking your wellness journey',
  { type: 'motivation' }
);
```

---

## Advanced: Topic-Based Notifications

Instead of sending to all users, use topics for targeted notifications:

### In App (Subscribe Users to Topics)

```swift
// In AppDelegate or appropriate view
Messaging.messaging().subscribe(toTopic: "all_users") { error in
    if let error = error {
        print("Error subscribing to topic: \(error)")
    }
}

// Subscribe to specific topics based on user preferences
if userWantsMotivation {
    Messaging.messaging().subscribe(toTopic: "motivation")
}
```

### Send to Topic

```javascript
const message = {
  notification: {
    title: 'Daily Motivation',
    body: 'Every small step counts towards your wellness goals!'
  },
  topic: 'all_users'
};

admin.messaging().send(message)
  .then((response) => {
    console.log('Successfully sent message:', response);
  })
  .catch((error) => {
    console.log('Error sending message:', error);
  });
```

---

## Best Practices

1. **Timing**: Send notifications at optimal times
   - Morning motivation: 8-9 AM
   - Evening reminder: 7-8 PM
   - Avoid late night/early morning

2. **Frequency**: Don't spam users
   - Max 1-2 notifications per day
   - Allow users to control notification preferences

3. **Personalization**: Use data payload to customize behavior
   - Deep link to specific screens
   - Include user's name if available

4. **Testing**: Always test with a small group first
   - Use "Send test message" in Firebase Console
   - Test on both iOS and Android if applicable

5. **Token Management**: Clean up invalid tokens
   - Remove tokens that consistently fail
   - Update tokens when users reinstall the app

6. **Analytics**: Track notification performance
   - Monitor open rates
   - A/B test different messages
   - Use Firebase Analytics for insights

---

## Scheduling Notifications

For recurring notifications (like daily reminders), use:

### Option 1: Cloud Functions (Recommended)

Deploy a Firebase Cloud Function that runs on a schedule:

```javascript
const functions = require('firebase-functions');
const admin = require('firebase-admin');

exports.dailyReminder = functions.pubsub
  .schedule('every day 19:00')
  .timeZone('America/New_York')
  .onRun(async (context) => {
    // Send notification to all users
    await sendToAllUsers(
      'Daily Check-in',
      'How was your day? Rate it in Today!'
    );
    return null;
  });
```

### Option 2: External Cron Job

Use a service like:
- **Heroku Scheduler**
- **AWS EventBridge**
- **Google Cloud Scheduler**
- **Cron on your own server**

---

## Monitoring & Analytics

Track notification performance in Firebase Console:

1. Go to Cloud Messaging → Reports
2. View metrics:
   - **Impressions**: How many devices received it
   - **Opens**: How many users opened the notification
   - **Conversion Rate**: Percentage of opens

---

## Troubleshooting

### Users not receiving notifications?

1. **Check APNs certificate** in Firebase Console
2. **Verify FCM token** is being saved to Firestore
3. **Check notification permissions** on device
4. **Test with a single token** first using Firebase Console
5. **Check device logs** in Xcode for errors

### Common Errors:

- `messaging/invalid-registration-token`: Token expired or invalid, remove from database
- `messaging/registration-token-not-registered`: User uninstalled app, remove token
- `messaging/authentication-error`: APNs certificate issue

---

## Security Considerations

1. **Never expose service account key** in client-side code
2. **Store FCM tokens securely** in Firestore with proper access rules
3. **Rate limit** notification sending to prevent abuse
4. **Validate notification content** to prevent injection attacks
5. **Use HTTPS** for all notification-related endpoints

---

## Summary

✅ **To send custom notifications to all users:**

1. Add push notification capability to Xcode project
2. Configure APNs in Firebase Console
3. Update app to request permission and save FCM tokens
4. Use Firebase Console for manual messages
5. Use Firebase Admin SDK for programmatic sending
6. Schedule recurring messages with Cloud Functions

**Quick Start:** Use Firebase Console → Cloud Messaging → "Send your first message" to test immediately!
