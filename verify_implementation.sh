#!/bin/bash

# SafeWalk Backend Verification Script
echo "🔍 SafeWalk Backend Implementation Verification"
echo "=============================================="

# Check if we're in the right directory
if [ ! -f "pubspec.yaml" ]; then
    echo "❌ Error: Please run this script from the Flutter project root directory"
    exit 1
fi

echo "✅ Project directory confirmed"

# Verify pubspec.yaml has Firebase dependencies
echo ""
echo "📦 Checking Dependencies..."
if grep -q "firebase_core" pubspec.yaml; then
    echo "✅ firebase_core found"
else
    echo "❌ firebase_core missing"
fi

if grep -q "firebase_auth" pubspec.yaml; then
    echo "✅ firebase_auth found"
else
    echo "❌ firebase_auth missing"
fi

if grep -q "cloud_firestore" pubspec.yaml; then
    echo "✅ cloud_firestore found"
else
    echo "❌ cloud_firestore missing"
fi

if grep -q "geolocator" pubspec.yaml; then
    echo "✅ geolocator found"
else
    echo "❌ geolocator missing"
fi

# Check for backend service files
echo ""
echo "🔧 Checking Backend Services..."
services=(
    "lib/services/auth_service.dart"
    "lib/services/firestore_service.dart"
    "lib/services/location_service.dart"
    "lib/services/sos_service.dart"
    "lib/services/notification_service.dart"
)

for service in "${services[@]}"; do
    if [ -f "$service" ]; then
        echo "✅ $service exists"
    else
        echo "❌ $service missing"
    fi
done

# Check for enhanced models
echo ""
echo "📊 Checking Data Models..."
models=(
    "lib/models/user_model.dart"
    "lib/models/tip_model.dart"
)

for model in "${models[@]}"; do
    if [ -f "$model" ]; then
        echo "✅ $model exists"
    else
        echo "❌ $model missing"
    fi
done

# Check for updated providers
echo ""
echo "🎯 Checking State Providers..."
providers=(
    "lib/providers/user_provider.dart"
    "lib/providers/tips_provider.dart"
)

for provider in "${providers[@]}"; do
    if [ -f "$provider" ]; then
        echo "✅ $provider exists"
    else
        echo "❌ $provider missing"
    fi
done

# Check Android permissions
echo ""
echo "🤖 Checking Android Configuration..."
if [ -f "android/app/src/main/AndroidManifest.xml" ]; then
    echo "✅ AndroidManifest.xml exists"
    
    # Check for key permissions
    if grep -q "android.permission.ACCESS_FINE_LOCATION" android/app/src/main/AndroidManifest.xml; then
        echo "✅ Location permission configured"
    else
        echo "❌ Location permission missing"
    fi
    
    if grep -q "android.permission.SEND_SMS" android/app/src/main/AndroidManifest.xml; then
        echo "✅ SMS permission configured"
    else
        echo "❌ SMS permission missing"
    fi
    
    if grep -q "android.permission.CALL_PHONE" android/app/src/main/AndroidManifest.xml; then
        echo "✅ Phone call permission configured"
    else
        echo "❌ Phone call permission missing"
    fi
else
    echo "❌ AndroidManifest.xml missing"
fi

# Check for documentation
echo ""
echo "📚 Checking Documentation..."
docs=(
    "BACKEND_SETUP.md"
    "IMPLEMENTATION_COMPLETE.md"
    "setup_firebase.sh"
)

for doc in "${docs[@]}"; do
    if [ -f "$doc" ]; then
        echo "✅ $doc exists"
    else
        echo "❌ $doc missing"
    fi
done

# Check for tests
echo ""
echo "🧪 Checking Test Files..."
if [ -f "test/backend_test.dart" ]; then
    echo "✅ Backend tests exist"
else
    echo "❌ Backend tests missing"
fi

# Final summary
echo ""
echo "🎯 Verification Complete!"
echo "========================="
echo ""
echo "Next Steps:"
echo "1. Run: chmod +x setup_firebase.sh && ./setup_firebase.sh"
echo "2. Configure Firebase project in Firebase Console"
echo "3. Add google-services.json to android/app/"
echo "4. Run: flutter pub get"
echo "5. Run: flutter run"
echo ""
echo "🚀 Your SafeWalk backend is ready for Firebase setup!"
