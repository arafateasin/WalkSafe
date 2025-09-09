# SafeWalk Backend Implementation Guide

## Overview

This guide provides step-by-step instructions to complete the Firebase backend implementation for the SafeWalk Women Safety App.

## 🚀 Quick Start

### 1. Firebase Project Setup

1. **Create Firebase Project**

   - Go to [Firebase Console](https://console.firebase.google.com/)
   - Click "Create a project"
   - Name it "safewalk-women-safety"
   - Enable Google Analytics (recommended)

2. **Enable Firebase Services**
   - **Authentication**: Enable Email/Password and Google Sign-In
   - **Firestore Database**: Create in production mode
   - **Storage**: Enable for profile images
   - **Cloud Messaging**: Enable for push notifications

### 2. Firebase Configuration

1. **Android Configuration**

   ```bash
   # Install Firebase CLI
   npm install -g firebase-tools

   # Login to Firebase
   firebase login

   # Initialize Firebase in your project
   cd safewalk
   firebase init
   ```

2. **Add Firebase Config**

   - Download `google-services.json` from Firebase Console
   - Place it in `android/app/` directory
   - Update `firebase_options.dart` with your project details

3. **Update Android Files**

   Add to `android/build.gradle`:

   ```gradle
   dependencies {
       classpath 'com.google.gms:google-services:4.3.15'
   }
   ```

   Add to `android/app/build.gradle`:

   ```gradle
   apply plugin: 'com.google.gms.google-services'

   dependencies {
       implementation 'com.google.firebase:firebase-bom:32.3.1'
   }
   ```

### 3. Firestore Database Setup

1. **Create Collections**

   ```javascript
   // Run this in Firestore Console > Rules
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       // Users can read/write their own data
       match /users/{userId} {
         allow read, write: if request.auth != null && request.auth.uid == userId;
       }

       // Tips are readable by all authenticated users
       match /tips/{tipId} {
         allow read: if request.auth != null;
         allow write: if request.auth != null &&
           get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
       }

       // SOS logs are readable/writable by owner
       match /sos_logs/{logId} {
         allow read, write: if request.auth != null &&
           resource.data.userId == request.auth.uid;
       }
     }
   }
   ```

2. **Initialize Default Data**
   Run this once in your app:
   ```dart
   // Call this when app starts for the first time
   await FirestoreService().initializeDefaultTips();
   ```

### 4. Authentication Setup

1. **Enable Sign-in Methods**

   - Go to Authentication > Sign-in method
   - Enable Email/Password
   - Enable Google Sign-in
   - Add your app's SHA certificate fingerprint

2. **Google Sign-In Setup**
   ```bash
   # Get SHA-1 fingerprint
   cd android
   ./gradlew signingReport
   ```
   Add the SHA-1 to Firebase Console > Project Settings > Your Apps

### 5. Storage Rules

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /profile_images/{userId}.jpg {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

### 6. Cloud Messaging Setup

1. **Upload APNs Key** (for iOS)
2. **Add Server Key** to your backend service
3. **Test Notifications** using Firebase Console

## 📱 Implementation Checklist

### ✅ Authentication

- [x] Email/Password signup and login
- [x] Google Sign-In integration
- [x] User document creation in Firestore
- [x] Password reset functionality
- [x] Account deletion

### ✅ User Management

- [x] Profile creation and updates
- [x] Profile image upload to Firebase Storage
- [x] Emergency contacts management
- [x] Settings (notifications, dark mode)
- [x] Real-time user data sync

### ✅ SOS Functionality

- [x] Location permission handling
- [x] GPS location fetching
- [x] SMS sending to emergency contacts
- [x] SOS alert logging in Firestore
- [x] Push notifications
- [x] Fake call feature
- [x] SOS cancellation

### ✅ Tips Management

- [x] Load tips from Firestore
- [x] Category filtering
- [x] Search functionality
- [x] Favorite tips
- [x] Default tips initialization

### ✅ Notifications

- [x] Local notifications
- [x] Firebase Cloud Messaging
- [x] Permission handling
- [x] Background message handling

## 🔧 Required Dependencies

All dependencies are already added to `pubspec.yaml`:

```yaml
dependencies:
  # Firebase
  firebase_core: ^3.6.0
  firebase_auth: ^5.3.1
  cloud_firestore: ^5.4.3
  firebase_storage: ^12.3.2
  firebase_messaging: ^15.1.3
  google_sign_in: ^6.2.1

  # Location & Notifications
  geolocator: ^13.0.1
  permission_handler: ^11.3.1
  flutter_local_notifications: ^18.0.1

  # Utils
  shared_preferences: ^2.3.2
  uuid: ^4.5.1
```

## 🚀 Running the App

1. **Install Dependencies**

   ```bash
   flutter pub get
   ```

2. **Run the App**

   ```bash
   flutter run
   ```

3. **Test Features**
   - Sign up with email/password or Google
   - Add emergency contacts in profile
   - Test SOS functionality
   - Browse safety tips
   - Test notifications

## 🧪 Testing Backend Features

### Test Authentication

```dart
// Test in your app
final authService = AuthService();

// Test email signup
await authService.signUpWithEmailPassword(
  email: 'test@example.com',
  password: 'password123',
  name: 'Test User',
);

// Test Google sign-in
await authService.signInWithGoogle();
```

### Test SOS Functionality

```dart
// Test SOS service
final sosService = SOSService();
final userProvider = Provider.of<UserProvider>(context);

// Test SOS test function
Map<String, dynamic> result = await sosService.testSOSFunctionality();
print(result);
```

### Test Notifications

```dart
// Test notification service
final notificationService = NotificationService();

await notificationService.showNotification(
  title: 'Test Notification',
  body: 'Backend integration test',
);
```

## 🔒 Security Considerations

1. **Firestore Security Rules** - Implemented to ensure users can only access their own data
2. **Authentication Required** - All features require user authentication
3. **Location Privacy** - Location data is only shared during SOS alerts
4. **Data Encryption** - Firebase handles encryption in transit and at rest
5. **API Keys Protection** - Use environment variables for sensitive keys

## 📊 Monitoring & Analytics

1. **Firebase Analytics** - Track app usage and feature adoption
2. **Crashlytics** - Monitor app crashes and errors
3. **Performance Monitoring** - Track app performance metrics
4. **SOS Analytics** - Monitor SOS alert frequency and success rates

## 🎯 Advanced Features (Optional)

1. **AI-Powered Tips** - Integrate with OpenAI API for dynamic safety tips
2. **Real-time Location Sharing** - Share live location with trusted contacts
3. **Geofencing** - Alert when entering/leaving safe zones
4. **Voice Commands** - Voice-activated SOS
5. **Wearable Integration** - Apple Watch/Wear OS support

## 🐛 Troubleshooting

### Common Issues

1. **Build Errors** - Ensure all dependencies are properly installed
2. **Authentication Issues** - Check Firebase configuration
3. **Location Not Working** - Verify location permissions
4. **Notifications Not Showing** - Check notification permissions
5. **Google Sign-In Issues** - Verify SHA-1 fingerprint

### Debug Commands

```bash
# Check Flutter doctor
flutter doctor

# Clean and rebuild
flutter clean && flutter pub get

# Check dependencies
flutter pub deps

# Run with verbose logging
flutter run -v
```

## 📞 Support

If you encounter any issues:

1. Check the troubleshooting section
2. Review Firebase Console logs
3. Use Flutter debugging tools
4. Check app permissions on device

## 🎉 Deployment

### Android Release

```bash
# Build release APK
flutter build apk --release

# Build App Bundle (recommended for Play Store)
flutter build appbundle --release
```

### iOS Release

```bash
# Build for iOS
flutter build ios --release
```

### Firebase Hosting (for web version)

```bash
# Build for web
flutter build web

# Deploy to Firebase Hosting
firebase deploy --only hosting
```

---

## Summary

The SafeWalk app now has a complete Firebase backend implementation with:

✅ **Authentication** - Email/Password + Google Sign-In  
✅ **User Management** - Profiles, settings, emergency contacts  
✅ **SOS System** - Location-based emergency alerts  
✅ **Safety Tips** - Dynamic content management  
✅ **Notifications** - Local and push notifications  
✅ **Security** - Proper access controls and data protection

The backend is production-ready and scalable for real-world deployment!
