# Mango Chats

A Flutter chat app with Firebase Auth, Firestore, and Storage.

## Features

- **Logo & branding**: Dark blue mango icon (app launcher + splash)
- **Screenshot alert**: Shows a warning when the user takes a screenshot
- **Profile picture**: Pick from gallery or camera and upload to Firebase Storage
- **Groups**: Create groups with a unique 6-character code; join via code
- **Contacts**: Find app users from device contacts (requires phone numbers in user profiles)
- **Admin panel**: View active users (set your UID in `lib/services/firebase_backend.dart`)
- **Voice / Video calls**: Placeholder buttons (coming soon)

## Setup

1. **Firebase**
   - Enable **Firebase Storage** in the Firebase Console.
   - Add Storage rules, e.g.:
     ```
     rules_version = '2';
     service firebase.storage {
       match /b/{bucket}/o {
         match /profiles/{userId}.jpg {
           allow read: if true;
           allow write: if request.auth != null && request.auth.uid == userId;
         }
       }
     }
     ```

2. **Admin access**
   - Open `lib/services/firebase_backend.dart`.
   - Replace `REPLACE_WITH_YOUR_FIREBASE_UID` with your Firebase Auth UID.
   - Find your UID in Firebase Console → Authentication → Users.

3. **Contacts (optional)**
   - To match contacts with app users, add a `phone` field to the `users` collection (normalized, e.g. `"+911234567890"`).
