# ECG Monitor App 🫀

A comprehensive, production-ready Flutter application for real-time ECG (Electrocardiogram) monitoring and analysis. This app connects to BLE-enabled ECG devices (BT05) to provide advanced heart health monitoring with AI-powered diagnostics.

![Flutter](https://img.shields.io/badge/Flutter-3.9.2-blue)
![License](https://img.shields.io/badge/license-MIT-green)

## 🌟 Features

### Core Features
- **User Profile & Onboarding**
  - Secure user registration and login
  - Multi-step onboarding wizard with health profile setup
  - Collection of age, sex, weight, medical conditions, and medications
  - Interactive tutorial on proper ECG recording technique

- **Real-Time ECG Recording**
  - Simple start/stop button for 30-second readings
  - Live ECG waveform visualization with smooth animations
  - Real-time signal quality indicator with feedback
  - Movement detection and noise alerts

- **Instant AI-Powered Analysis**
  - Automatic rhythm classification (Normal Sinus Rhythm, AFib, Tachycardia, Bradycardia, PVCs, LBBB, RBBB, STEMI)
  - Heart rate calculation (BPM)
  - Heart Rate Variability (HRV) measurement
  - Signal quality assessment

- **Data & History Dashboard**
  - Chronological log of all ECG readings
  - Interactive charts showing heart rate trends over time
  - Detailed view of historical readings with full waveform
  - Quick stats and analytics

- **Symptom & Activity Logging**
  - Post-reading symptom entry (Palpitations, Chest Pain, Shortness of Breath, etc.)
  - Activity context logging (At Rest, After Exercise, etc.)
  - Custom notes for each reading

- **Sharing & Export**
  - Clinical-grade PDF report generation
  - "Share with Doctor" functionality via email or secure messaging
  - Professional PDF format with complete ECG analysis

### Advanced & AI-Powered Features
- **Comprehensive Diagnostics**
  - Detection of 8+ rhythm abnormalities
  - Advanced arrhythmia classification
  - STEMI (Heart Attack) detection alerts

- **Advanced Measurements**
  - PR Interval calculation
  - QRS Duration measurement
  - QT/QTc Interval computation (Bazett's formula)
  - HRV analysis for stress and recovery assessment

- **AI Risk Stratification**
  - Personalized risk score (0-100) based on ECG patterns
  - Health profile integration for accurate risk assessment
  - Anomaly detection with detailed reporting

- **Enhanced Signal Processing**
  - AI-powered noise filtering
  - Artifact removal
  - Adaptive R-peak detection

- **Multi-Lead Support (Future)**
  - Architecture designed for 6-lead and 12-lead expansion
  - Compatible with advanced ECG hardware

## 🏗️ Architecture

### Project Structure
```
lib/
├── main.dart                    # App entry point with provider setup
├── models/                      # Data models
│   ├── user_profile.dart        # User profile model
│   └── ecg_reading.dart         # ECG reading model with enums
├── services/                    # Business logic layer
│   ├── ble_service.dart         # Singleton BLE manager for BT05
│   ├── ai_analysis_service.dart # AI/ML analysis engine
│   ├── storage_service.dart     # Local data persistence
│   └── pdf_export_service.dart  # PDF generation & sharing
├── screens/                     # UI screens
│   ├── login_screen.dart        # Authentication
│   ├── onboarding_screen.dart   # Multi-step onboarding
│   ├── home_screen.dart         # Dashboard with trends
│   ├── recording_screen.dart    # Live ECG recording
│   ├── results_screen.dart      # Analysis results
│   ├── reading_detail_screen.dart # Historical reading detail
│   └── profile_screen.dart      # User profile management
├── widgets/                     # Reusable widgets
│   └── ecg_waveform_painter.dart # Custom ECG visualization
└── utils/                       # Utilities
    ├── constants.dart           # App constants
    └── theme.dart               # App theming

```

### Key Technologies
- **State Management**: Provider pattern
- **BLE Communication**: flutter_blue_plus (Singleton pattern for single device management)
- **Local Storage**: shared_preferences + sqflite
- **Charts**: fl_chart + syncfusion_flutter_charts
- **PDF Generation**: pdf + printing
- **UI**: Material Design 3 with custom theming

## 🚀 Getting Started

### Prerequisites
- Flutter SDK 3.9.2 or higher
- Dart SDK 3.9.2 or higher
- Android Studio / Xcode for mobile development
- BT05 Bluetooth ECG device

### Installation

1. **Clone the repository**
   ```bash
   git clone <your-repo-url>
   cd ecg
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   flutter run
   ```

### BT05 Device Setup
1. Power on your BT05 ECG device
2. Ensure Bluetooth is enabled on your phone
3. Launch the app and tap "New Reading"
4. The app will automatically scan and connect to your BT05 device

## 📱 Usage

### First Time Setup
1. **Sign Up**: Create an account with email and password
2. **Onboarding**: Complete the 5-step onboarding wizard
   - Welcome screen with feature overview
   - Basic information (age, sex, weight)
   - Known medical conditions
   - Current medications
   - Tutorial on proper ECG recording

### Taking an ECG Reading
1. Tap the "New Reading" button on the home screen
2. Ensure BT05 device is connected (check status indicator)
3. Place fingers on electrodes as instructed
4. Tap "Start Recording" and stay still for 30 seconds
5. Wait for AI analysis (2-3 seconds)
6. Review results and add symptoms/activity context
7. Save the reading to your history

### Viewing History
- Access all past readings from the home screen
- View detailed analysis and full waveform
- Export readings as PDF for sharing with doctors

## 🔒 Permissions

### Android
- `BLUETOOTH` / `BLUETOOTH_ADMIN` - Connect to BT05 device
- `BLUETOOTH_SCAN` / `BLUETOOTH_CONNECT` - Scan and connect
- `ACCESS_FINE_LOCATION` - Required for BLE scanning on Android
- `INTERNET` - For future cloud sync features
- `WRITE_EXTERNAL_STORAGE` - PDF export

### iOS
- `NSBluetoothAlwaysUsageDescription` - BLE access
- `NSLocationWhenInUseUsageDescription` - Required for BLE

## 🧪 Testing
```bash
flutter test
```

## 📦 Building for Production

### Android
```bash
flutter build apk --release
# or for app bundle
flutter build appbundle --release
```

### iOS
```bash
flutter build ios --release
```

## 🎨 Customization

### Theme
Edit `lib/utils/theme.dart` to customize colors and styles.

### BLE Device Name
Change the `targetDeviceName` constant in `lib/services/ble_service.dart`:
```dart
static const String targetDeviceName = 'YOUR_DEVICE_NAME';
```

## 🔮 Future Enhancements
- [ ] Cloud sync for multi-device access
- [ ] Real-time doctor consultation
- [ ] 6-lead and 12-lead ECG support
- [ ] Integration with Apple Health / Google Fit
- [ ] ML model training on device
- [ ] Medication reminders
- [ ] Emergency contact alerts
- [ ] Wear OS / watchOS companion apps

## 📄 License
This project is licensed under the MIT License - see the LICENSE file for details.

## 🤝 Contributing
Contributions are welcome! Please feel free to submit a Pull Request.

## ⚠️ Disclaimer
This app is for informational purposes only and should not be used as a substitute for professional medical advice, diagnosis, or treatment. Always consult with a qualified healthcare provider for medical concerns.

## 📧 Support
For issues, questions, or feature requests, please open an issue on GitHub.

---

Built with ❤️ using Flutter
