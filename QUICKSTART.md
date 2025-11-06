# 🚀 Quick Start Guide - ECG Monitor App

## Prerequisites Check
- [ ] Flutter SDK installed (3.9.2+)
- [ ] Android Studio or Xcode installed
- [ ] BT05 ECG device available
- [ ] Physical device or emulator with Bluetooth

## Installation (5 minutes)

### 1. Get Dependencies
```bash
cd "/Users/vignesh/flutter apps/ecg/ecg"
flutter pub get
```

### 2. Verify Installation
```bash
flutter doctor
```

### 3. Run the App
```bash
# For Android
flutter run

# For iOS
flutter run
```

## First Run Experience

### Step 1: Splash Screen (2 seconds)
The app will show a beautiful splash screen with the ECG Monitor branding.

### Step 2: Sign Up
1. Tap "Don't have an account? Sign Up"
2. Enter:
   - Full Name
   - Email address
   - Password (min 6 characters)
   - Confirm password
3. Tap "Sign Up"

### Step 3: Complete Onboarding (5 steps)

#### Page 1: Welcome
- Read about the app features
- Tap "Continue"

#### Page 2: Basic Information
- Enter your age (required)
- Select your sex (Male/Female/Other)
- Enter weight (optional, in kg)
- Tap "Continue"

#### Page 3: Known Conditions
- Select any medical conditions you have
- Or select "None"
- Tap "Continue"

#### Page 4: Current Medications
- Select any medications you're taking
- Or select "None"
- Tap "Continue"

#### Page 5: Tutorial
- Read the 4-step guide on taking ECG readings
- Tap "Get Started"

### Step 4: Home Dashboard
You'll see:
- Welcome message with your name
- BLE connection status (Disconnected initially)
- Empty readings message
- "New Reading" button at the bottom

## Taking Your First ECG Reading

### 1. Prepare BT05 Device
- Power on your BT05 ECG device
- Ensure Bluetooth is enabled on your phone
- Keep device within range (< 10 meters)

### 2. Start Recording
1. Tap the "New Reading" floating button
2. App will automatically scan for BT05
3. Wait for "BT05 connected successfully!" message
4. Signal quality indicator will show at top
5. Place fingers on electrodes
6. Tap "Start Recording" button
7. Hold still for 30 seconds
8. Watch the live ECG waveform

### 3. View Results
- After 30 seconds (or manual stop), analysis begins
- Wait 2-3 seconds for AI processing
- Review:
  - Classification (Normal/AFib/etc.)
  - Heart Rate (BPM)
  - HRV (if available)
  - Detailed measurements
  - Risk score

### 4. Add Context
1. Tap "Symptoms" to select any you experienced
2. Tap "Activity" to note what you were doing
3. Add custom notes if needed
4. Tap "Save & Done"

### 5. View History
- Return to home screen
- See your reading in "Recent Readings"
- View trends in the heart rate chart
- Tap any reading to see full details

## Features to Try

### Export & Share
1. Open any reading from history
2. Tap the PDF icon (top right) to generate report
3. Tap the share icon to send to doctor

### Profile Management
1. Tap the profile icon (top right on home)
2. View your health information
3. Edit profile (name, age, sex, weight)
4. Manage emergency contacts
5. Track medications
6. Configure settings (notifications, dark mode, cloud backup)

### Dashboard
- Pull down to refresh
- View heart rate trends over time
- See quick stats (Latest HR, Average HR)
- Check BLE connection status

## Testing Without BT05 Device

The app works without a real BT05 device:
- Recording screen will show connection error
- You can use mock data for testing
- All UI features are fully functional

To test with mock data:
1. Comment out the BLE connection check in `recording_screen.dart`
2. Add mock data generation in the recording method
3. Run the app

## Troubleshooting

### BT05 Not Found
- ✅ Check if device is powered on
- ✅ Enable Bluetooth on phone
- ✅ Move closer to device
- ✅ Restart Bluetooth
- ✅ Force close and restart app

### Connection Lost During Recording
- ✅ Check battery level of BT05
- ✅ Ensure stable finger placement
- ✅ Keep phone near device
- ✅ Avoid interference from other devices

### Poor Signal Quality
- ✅ Clean electrodes
- ✅ Ensure firm finger contact
- ✅ Stay still during recording
- ✅ Avoid talking or moving

### App Crashes
- ✅ Check Flutter version: `flutter --version`
- ✅ Clear app data
- ✅ Reinstall app
- ✅ Check device logs

## Default Credentials (For Testing)
- Any email/password combination works
- No actual authentication backend
- Data stored locally on device

## Key Screens

1. **Login** → Sign Up → Onboarding → Home
2. **Home** → New Reading → Recording → Results → Home
3. **Home** → Reading History → Detail → Export PDF
4. **Home** → Profile → View Info → Logout

## Tips for Best Results

### Recording
- 📍 Sit or lie down comfortably
- 🤫 Stay quiet and still
- 🫁 Breathe normally
- 📱 Keep phone stable
- ⏱️ Complete full 30 seconds

### Daily Use
- 📅 Take readings at same time daily
- 💊 Note medication timing
- 🏃 Record before/after exercise
- ☕ Note caffeine intake
- 😰 Monitor stress levels

## Performance Tips
- Close other apps during recording
- Ensure good battery level (>20%)
- Use airplane mode (with BLE enabled)
- Avoid calls during recording

## Data Privacy
- ✅ All data stored locally
- ✅ No cloud backup (by default)
- ✅ No tracking or analytics
- ✅ You control your data

## Next Steps
1. ✅ Complete your first reading
2. ✅ Export your first PDF
3. ✅ Track trends over a week
4. ✅ Share results with your doctor
5. ✅ Explore all features

## Support
- 📖 Read the full [README.md](README.md)
- 🎯 Check [FEATURES.md](FEATURES.md) for complete list
- 🐛 Report issues on GitHub
- 💬 Community support available

---

## Quick Command Reference

```bash
# Install dependencies
flutter pub get

# Run app
flutter run

# Run on specific device
flutter run -d <device-id>

# Build release APK
flutter build apk --release

# Build iOS
flutter build ios --release

# Check for errors
flutter analyze

# Run tests
flutter test

# Clean build
flutter clean && flutter pub get

# Check device list
flutter devices
```

---

**Congratulations!** 🎉 You now have a fully functional ECG monitoring app. Start taking readings and tracking your heart health!

For questions or issues, please refer to the main README.md or open an issue on GitHub.
