#!/bin/bash

# Firebase Configuration Script for ECG App

echo "🔥 Firebase Setup Script for ECG App"
echo "===================================="
echo ""

# Add flutterfire to PATH
export PATH="$PATH":"$HOME/.pub-cache/bin"

# Check if flutterfire is installed
if ! command -v flutterfire &> /dev/null; then
    echo "❌ flutterfire CLI not found. Installing..."
    dart pub global activate flutterfire_cli
    echo "✅ flutterfire CLI installed"
fi

echo ""
echo "📋 Running Firebase configuration..."
echo "Project: ecgapp-86a0a"
echo "Platforms: Android, iOS"
echo ""

# Run flutterfire configure
flutterfire configure \
    --project=ecgapp-86a0a \
    --platforms=android,ios \
    --out=lib/firebase_options.dart \
    --yes

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Firebase configuration completed successfully!"
    echo ""
    echo "📝 Next steps:"
    echo "1. Check that google-services.json is in android/app/"
    echo "2. Check that GoogleService-Info.plist is in ios/Runner/"
    echo "3. Enable Email/Password authentication in Firebase Console"
    echo "4. Create Firestore database in Firebase Console"
    echo "5. Setup Firebase Storage in Firebase Console"
    echo "6. Run: flutter run"
else
    echo ""
    echo "⚠️  Automatic configuration failed."
    echo ""
    echo "📖 Please follow the manual setup guide in FIREBASE_SETUP.md"
    echo "   - Add Android app manually in Firebase Console"
    echo "   - Add iOS app manually in Firebase Console"
    echo "   - Download config files and place them in the correct directories"
fi
