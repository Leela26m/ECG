# Firebase Setup Guide for ECG App

## ✅ What's Already Done

1. ✅ Firebase packages added to `pubspec.yaml`
2. ✅ Firebase initialized in `main.dart`
3. ✅ `FirebaseService` created with auth, Firestore, and Storage
4. ✅ Android Gradle files configured for Firebase
5. ✅ `firebase_options.dart` template created

## 🔧 What You Need to Do

### Step 1: Add Apps in Firebase Console

Go to your Firebase project: https://console.firebase.google.com/project/ecgapp-86a0a

#### For Android:
1. Click "Add app" → Select **Android** icon (🤖)
2. **Package name:** `com.example.ecg`
3. **App nickname:** `ECG Monitor Android` (optional)
4. Click "Register app"
5. **Download** `google-services.json`
6. **Place it** in: `android/app/google-services.json`

#### For iOS:
1. Click "Add app" → Select **iOS** icon (🍎)
2. **Bundle ID:** `com.example.ecg`
3. **App nickname:** `ECG Monitor iOS` (optional)
4. Click "Register app"
5. **Download** `GoogleService-Info.plist`
6. **Place it** in: `ios/Runner/GoogleService-Info.plist`

### Step 2: Update firebase_options.dart

After adding the apps in Firebase Console, run this command to auto-generate the correct configuration:

```bash
flutterfire configure --project=ecgapp-86a0a
```

**OR** manually update `lib/firebase_options.dart` with the values from Firebase Console:
- Go to Project Settings → Your apps
- Copy API Key, App ID, and Messaging Sender ID for each platform
- Replace the `YOUR_*_API_KEY` placeholders in `firebase_options.dart`

### Step 3: Enable Authentication

1. In Firebase Console, go to **Authentication**
2. Click "Get started"
3. Select **Email/Password** sign-in method
4. **Enable** the Email/Password provider
5. Click "Save"

### Step 4: Create Firestore Database

1. In Firebase Console, go to **Firestore Database**
2. Click "Create database"
3. Select **Production mode** (or Test mode for development)
4. Choose a location close to your users
5. Click "Enable"

### Step 5: Setup Storage

1. In Firebase Console, go to **Storage**
2. Click "Get started"
3. Select **Production mode** (or Test mode)
4. Click "Done"

### Step 6: Test the Setup

Run your app:

```bash
flutter run
```

Try to:
- ✅ Sign up with email/password
- ✅ Sign in
- ✅ Record an ECG reading
- ✅ View history (should sync from Firestore)

## 🔐 Security Rules (Important!)

### Firestore Rules
In Firebase Console → Firestore Database → Rules, use:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can only read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // ECG readings are tied to user
    match /ecg_readings/{readingId} {
      allow read, write: if request.auth != null && 
                            request.auth.uid == resource.data.userId;
      allow create: if request.auth != null && 
                       request.auth.uid == request.resource.data.userId;
    }
  }
}
```

### Storage Rules
In Firebase Console → Storage → Rules, use:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /ecg_data/{userId}/{allPaths=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

## 📱 Platform-Specific Notes

### iOS Additional Setup
If you're testing on iOS, you may need to:
1. Open `ios/Runner.xcworkspace` in Xcode
2. Add `GoogleService-Info.plist` to the Runner target
3. Update minimum deployment target to iOS 12.0+ in Xcode

### Android Additional Setup
- Make sure `google-services.json` is in `android/app/` directory
- Minimum SDK should be 21+ (already set in your config)

## 🐛 Troubleshooting

### "No Firebase App has been created"
- Make sure you've added the config files (`google-services.json` and `GoogleService-Info.plist`)
- Run `flutter clean` and rebuild

### "FlutterFire CLI command not found"
```bash
export PATH="$PATH":"$HOME/.pub-cache/bin"
# Add this line to your ~/.zshrc to make it permanent
```

### "Failed to create Android app"
- Manually add the app in Firebase Console (see Step 1)
- Then run `flutterfire configure` to generate the options file

## 🎉 You're All Set!

Once you complete these steps, your ECG app will have:
- ✅ Cloud authentication
- ✅ Real-time data sync across devices
- ✅ Secure storage for ECG readings
- ✅ Automatic backup

Need help? Check the Firebase documentation: https://firebase.google.com/docs/flutter/setup
