# SafeWalk 🚶‍♀️🛡️

**SafeWalk** is a comprehensive personal safety mobile application built with Flutter. It provides users with essential safety features including emergency SOS alerts, location tracking, safety tips, and emergency contact management.

## 🌟 Features

### 🆘 Emergency SOS System

- **Quick SOS Alert**: Instant emergency alerts with 5-second countdown
- **Location Sharing**: Automatic GPS location sharing with emergency contacts
- **SMS Integration**: Sends emergency messages in format: `EMERGENCY: [Name] in danger! Location: [lat,lng]. Map: [Google Maps link]`
- **Voice Recording**: 30-second automatic voice recording during emergencies
- **Real-time Tracking**: Continuous location sharing during active emergencies

### 👥 Emergency Contacts Management

- Add and manage multiple emergency contacts
- Quick call functionality
- Automatic contact validation
- Contact import from phone directory

### 💡 Safety Tips & Resources

- Curated safety tips and guidelines
- Offline fallback tips system
- Interactive chatbot interface
- Regular safety reminders

### 🔐 User Profile & Settings

- Secure user authentication with Firebase Auth
- Profile image upload and management
- Personal information management
- Dark/Light theme toggle
- Notification preferences

### 🗺️ Location Services

- Real-time GPS tracking
- Location history
- Geocoding and reverse geocoding
- Google Maps integration

## 🛠️ Technical Stack

### Frontend

- **Framework**: Flutter 3.x
- **Language**: Dart
- **State Management**: Provider Pattern
- **UI**: Material Design 3

### Backend & Services

- **Authentication**: Firebase Auth
- **Database**: Cloud Firestore
- **Storage**: Firebase Storage
- **Messaging**: Firebase Cloud Messaging (FCM)
- **Maps**: Google Maps API
- **Location**: Geolocator & Geocoding

### Key Dependencies

```yaml
dependencies:
  flutter: sdk: flutter
  firebase_core: ^2.24.2
  firebase_auth: ^4.15.3
  cloud_firestore: ^4.13.6
  firebase_storage: ^11.5.6
  firebase_messaging: ^14.7.10
  google_maps_flutter: ^2.5.0
  geolocator: ^10.1.0
  geocoding: ^2.1.1
  provider: ^6.1.1
  image_picker: ^1.0.4
  url_launcher: ^6.2.1
  permission_handler: ^11.0.1
  flutter_local_notifications: ^16.2.0
```

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (3.0+)
- Dart SDK
- Android Studio / VS Code
- Firebase account
- Google Maps API key

### Installation

1. **Clone the repository**

   ```bash
   git clone https://github.com/your-username/safewalk.git
   cd safewalk
   ```

2. **Install dependencies**

   ```bash
   flutter pub get
   ```

3. **Firebase Setup**

   ```bash
   # Run the setup script
   ./setup_firebase.sh
   ```

4. **Configure Google Maps**

   - Add your Google Maps API key to `android/app/src/main/AndroidManifest.xml`
   - Add API key to `ios/Runner/AppDelegate.swift`

5. **Run the application**
   ```bash
   flutter run
   ```

## 📱 Supported Platforms

- ✅ **Android** (API 21+)
- ✅ **iOS** (iOS 12+)
- 🔄 **Web** (Limited features)

## 🔧 Configuration

### Firebase Configuration

1. Create a new Firebase project
2. Enable Authentication, Firestore, Storage, and FCM
3. Download `google-services.json` for Android
4. Download `GoogleService-Info.plist` for iOS
5. Configure Firestore security rules

### Environment Setup

Create `.env` file in the root directory:

```env
GOOGLE_MAPS_API_KEY=your_api_key_here
FIREBASE_PROJECT_ID=your_project_id
```

## 📖 Usage

### For Users

1. **Sign Up/Login**: Create account or login with existing credentials
2. **Setup Profile**: Add personal information and emergency contacts
3. **Emergency Use**: Long-press SOS button for immediate emergency alert
4. **Safety Tips**: Browse safety guidelines and tips
5. **Settings**: Customize notifications and preferences

### For Developers

- **Code Structure**: Follows clean architecture principles
- **State Management**: Uses Provider for state management
- **Error Handling**: Comprehensive error handling and fallback systems
- **Testing**: Unit and widget tests included

## 🧪 Testing

```bash
# Run all tests
flutter test

# Run specific test files
flutter test test/widget_test.dart

# Run backend tests
flutter test test/backend_test.dart
```

## 📦 Building for Production

### Android APK

```bash
flutter build apk --release
```

### Android App Bundle

```bash
flutter build appbundle --release
```

### iOS

```bash
flutter build ios --release
```

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 👨‍💻 Authors

- **Your Name** - _Initial work_ - [YourGitHub](https://github.com/yourusername)

## 🙏 Acknowledgments

- Flutter team for the amazing framework
- Firebase for backend services
- Google Maps for location services
- Material Design for UI components

## 📞 Support

For support, email support@safewalk.com or join our Slack channel.

## 🔗 Links

- [Documentation](https://docs.safewalk.com)
- [Website](https://safewalk.com)
- [Privacy Policy](https://safewalk.com/privacy)
- [Terms of Service](https://safewalk.com/terms)

---

**Made with ❤️ for personal safety and security**
