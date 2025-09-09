#!/bin/bash

# SafeWalk Firebase Setup Script
# This script helps set up Firebase for the SafeWalk app

echo "🔥 SafeWalk Firebase Setup Script"
echo "=================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# Check if Flutter is installed
check_flutter() {
    print_info "Checking Flutter installation..."
    if command -v flutter &> /dev/null; then
        FLUTTER_VERSION=$(flutter --version | head -n 1)
        print_status "Flutter found: $FLUTTER_VERSION"
    else
        print_error "Flutter is not installed. Please install Flutter first."
        exit 1
    fi
}

# Check if Firebase CLI is installed
check_firebase_cli() {
    print_info "Checking Firebase CLI..."
    if command -v firebase &> /dev/null; then
        FIREBASE_VERSION=$(firebase --version)
        print_status "Firebase CLI found: $FIREBASE_VERSION"
    else
        print_warning "Firebase CLI not found. Installing..."
        npm install -g firebase-tools
        if [ $? -eq 0 ]; then
            print_status "Firebase CLI installed successfully"
        else
            print_error "Failed to install Firebase CLI"
            exit 1
        fi
    fi
}

# Login to Firebase
firebase_login() {
    print_info "Logging into Firebase..."
    firebase login
    if [ $? -eq 0 ]; then
        print_status "Successfully logged into Firebase"
    else
        print_error "Failed to login to Firebase"
        exit 1
    fi
}

# Initialize Firebase project
firebase_init() {
    print_info "Initializing Firebase project..."
    
    echo "Please select the following options when prompted:"
    echo "- Functions: No"
    echo "- Firestore: Yes"
    echo "- Storage: Yes"
    echo "- Hosting: No (unless you want web hosting)"
    echo "- Emulators: Optional"
    
    firebase init
    
    if [ $? -eq 0 ]; then
        print_status "Firebase project initialized"
    else
        print_error "Failed to initialize Firebase project"
        exit 1
    fi
}

# Install Flutter dependencies
install_dependencies() {
    print_info "Installing Flutter dependencies..."
    flutter pub get
    
    if [ $? -eq 0 ]; then
        print_status "Dependencies installed successfully"
    else
        print_error "Failed to install dependencies"
        exit 1
    fi
}

# Configure Firebase for Flutter
configure_firebase_flutter() {
    print_info "Configuring Firebase for Flutter..."
    
    # Install Firebase CLI tools for Flutter
    dart pub global activate flutterfire_cli
    
    # Configure Firebase
    flutterfire configure
    
    if [ $? -eq 0 ]; then
        print_status "Firebase configured for Flutter"
    else
        print_error "Failed to configure Firebase for Flutter"
        exit 1
    fi
}

# Set up Firestore security rules
setup_firestore_rules() {
    print_info "Setting up Firestore security rules..."
    
    cat > firestore.rules << EOF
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
        get(/databases/\$(database)/documents/users/\$(request.auth.uid)).data.role == 'admin';
    }
    
    // SOS logs are readable/writable by owner
    match /sos_logs/{logId} {
      allow read, write: if request.auth != null && 
        resource.data.userId == request.auth.uid;
    }
  }
}
EOF

    print_status "Firestore rules created in firestore.rules"
    print_info "Deploy with: firebase deploy --only firestore:rules"
}

# Set up Storage security rules
setup_storage_rules() {
    print_info "Setting up Storage security rules..."
    
    cat > storage.rules << EOF
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /profile_images/{userId}.jpg {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    match /profile_images/{userId}/{allPaths=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
EOF

    print_status "Storage rules created in storage.rules"
    print_info "Deploy with: firebase deploy --only storage"
}

# Create environment configuration
create_env_config() {
    print_info "Creating environment configuration..."
    
    cat > .env << EOF
# SafeWalk Environment Configuration
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_API_KEY=your-api-key
FIREBASE_APP_ID=your-app-id
FIREBASE_MESSAGING_SENDER_ID=your-sender-id

# Additional configuration
APP_NAME=SafeWalk
APP_VERSION=1.0.0
ENVIRONMENT=development

# Features flags
ENABLE_ANALYTICS=true
ENABLE_CRASHLYTICS=true
ENABLE_PERFORMANCE_MONITORING=true
EOF

    print_status "Environment configuration created in .env"
    print_warning "Please update .env with your actual Firebase configuration"
}

# Create initialization script
create_init_script() {
    print_info "Creating initialization script..."
    
    cat > lib/utils/firebase_init.dart << 'EOF'
import 'package:firebase_core/firebase_core.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../firebase_options.dart';

class FirebaseInit {
  static bool _initialized = false;
  
  static Future<void> initialize() async {
    if (_initialized) return;
    
    try {
      // Initialize Firebase
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      
      // Initialize services
      await NotificationService().initialize();
      
      // Initialize default data (run once)
      await _initializeDefaultData();
      
      _initialized = true;
      print('✅ Firebase initialized successfully');
    } catch (e) {
      print('❌ Firebase initialization failed: $e');
      rethrow;
    }
  }
  
  static Future<void> _initializeDefaultData() async {
    try {
      final firestoreService = FirestoreService();
      
      // Check if tips collection exists
      final tips = await firestoreService.getAllTips();
      if (tips.isEmpty) {
        print('🔄 Initializing default tips...');
        await firestoreService.initializeDefaultTips();
        print('✅ Default tips initialized');
      }
    } catch (e) {
      print('⚠️ Failed to initialize default data: $e');
    }
  }
}
EOF

    print_status "Firebase initialization script created"
}

# Run tests
run_tests() {
    print_info "Running tests..."
    
    # Check if the app builds
    flutter analyze
    if [ $? -eq 0 ]; then
        print_status "Code analysis passed"
    else
        print_warning "Code analysis found issues"
    fi
    
    # Try to build
    flutter build apk --debug
    if [ $? -eq 0 ]; then
        print_status "Debug build successful"
    else
        print_error "Debug build failed"
    fi
}

# Generate SHA-1 fingerprint for Android
generate_sha1() {
    print_info "Generating SHA-1 fingerprint for Android..."
    
    if [ -d "android" ]; then
        cd android
        ./gradlew signingReport
        cd ..
        print_status "SHA-1 fingerprint generated"
        print_info "Copy the SHA-1 from the output above and add it to Firebase Console"
    else
        print_error "Android directory not found"
    fi
}

# Main setup function
main() {
    echo ""
    print_info "Starting SafeWalk Firebase setup..."
    echo ""
    
    # Check prerequisites
    check_flutter
    check_firebase_cli
    
    echo ""
    print_info "Setting up Firebase..."
    
    # Firebase setup
    firebase_login
    firebase_init
    
    echo ""
    print_info "Configuring Flutter project..."
    
    # Flutter configuration
    install_dependencies
    configure_firebase_flutter
    
    echo ""
    print_info "Creating configuration files..."
    
    # Create configuration files
    setup_firestore_rules
    setup_storage_rules
    create_env_config
    create_init_script
    
    echo ""
    print_info "Running validation tests..."
    
    # Tests
    run_tests
    generate_sha1
    
    echo ""
    print_status "Setup completed! 🎉"
    echo ""
    print_info "Next steps:"
    echo "1. Update .env with your Firebase configuration"
    echo "2. Add SHA-1 fingerprint to Firebase Console"
    echo "3. Deploy Firestore and Storage rules:"
    echo "   firebase deploy --only firestore:rules,storage"
    echo "4. Enable Authentication methods in Firebase Console"
    echo "5. Test the app: flutter run"
    echo ""
    print_warning "Don't forget to add google-services.json to android/app/"
    echo ""
}

# Run the main function
main "$@"
