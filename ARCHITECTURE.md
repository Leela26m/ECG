```
┌─────────────────────────────────────────────────────────────────┐
│                    ECG MONITOR APP STRUCTURE                     │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│                         MAIN.DART                                │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  ECGMonitorApp (MaterialApp)                             │   │
│  │    ├─ MultiProvider (BLEService)                         │   │
│  │    ├─ Theme Configuration                                │   │
│  │    └─ SplashScreen (Checks Auth Status)                  │   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
                              ↓
                    ┌─────────┴─────────┐
                    ↓                   ↓
            ┌───────────────┐   ┌───────────────┐
            │ LoginScreen   │   │  HomeScreen   │
            │  (if not      │   │  (if logged   │
            │   logged in)  │   │      in)      │
            └───────────────┘   └───────────────┘
                    ↓                   ↓
            ┌───────────────┐   ┌───────────────────────┐
            │ SignUpScreen  │   │  Dashboard Features   │
            └───────────────┘   │  ├─ Welcome Card      │
                    ↓           │  ├─ Stats (HR, Avg)   │
            ┌───────────────┐   │  ├─ Trend Charts      │
            │  Onboarding   │   │  ├─ Recent Readings   │
            │   (5 Steps)   │   │  └─ Floating Button   │
            └───────────────┘   └───────────────────────┘
                    ↓                   ↓
            ┌───────────────────────────────────┐
            │         HomeScreen                │
            └───────────────────────────────────┘


┌─────────────────────────────────────────────────────────────────┐
│                        CORE SERVICES                             │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  BLEService (Singleton)                                   │  │
│  │  ├─ scanForDevice()                                       │  │
│  │  ├─ connectToDevice(device)                               │  │
│  │  ├─ ecgDataStream (StreamController)                      │  │
│  │  ├─ signalQualityStream                                   │  │
│  │  └─ disconnect()                                          │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  AIAnalysisService                                        │  │
│  │  ├─ analyzeECG(data, duration)                            │  │
│  │  ├─ _detectRPeaks()                                       │  │
│  │  ├─ _classifyRhythm()                                     │  │
│  │  ├─ _calculateIntervals()                                 │  │
│  │  ├─ _calculateHRV()                                       │  │
│  │  └─ _calculateRiskScore()                                 │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  StorageService                                           │  │
│  │  ├─ saveUserProfile(user)                                 │  │
│  │  ├─ getUserProfile()                                      │  │
│  │  ├─ saveECGReading(reading)                               │  │
│  │  ├─ getECGReadings()                                      │  │
│  │  └─ updateECGReading(reading)                             │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  PDFExportService                                         │  │
│  │  ├─ generatePDFReport(reading, user)                      │  │
│  │  ├─ sharePDFReport(reading, user)                         │  │
│  │  └─ printPDFReport(reading, user)                         │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘


┌─────────────────────────────────────────────────────────────────┐
│                     SCREEN FLOW DIAGRAM                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Login → SignUp → Onboarding → Home                             │
│    ↑                             ↓                              │
│    └────────── Logout ←──── Profile                             │
│                                                                  │
│  Home → Recording → Results → Home                              │
│    ↓                                                             │
│  History → DetailView → Export PDF                              │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘


┌─────────────────────────────────────────────────────────────────┐
│                    RECORDING FLOW                                │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  1. User taps "New Reading"                                     │
│          ↓                                                       │
│  2. RecordingScreen opens                                       │
│          ↓                                                       │
│  3. BLE Service scans for BT05                                  │
│          ↓                                                       │
│  4. Connection established                                      │
│          ↓                                                       │
│  5. User taps "Start Recording"                                 │
│          ↓                                                       │
│  6. ECG data streams (30 seconds)                               │
│     ├─ Live waveform display                                    │
│     ├─ Signal quality monitoring                                │
│     └─ Sample counter                                           │
│          ↓                                                       │
│  7. Recording stops (auto/manual)                               │
│          ↓                                                       │
│  8. AI Analysis (2-3 seconds)                                   │
│     ├─ Heart rate calculation                                   │
│     ├─ Rhythm classification                                    │
│     ├─ Interval measurements                                    │
│     ├─ HRV calculation                                          │
│     └─ Risk assessment                                          │
│          ↓                                                       │
│  9. ResultsScreen displays                                      │
│     ├─ Classification                                           │
│     ├─ Measurements                                             │
│     ├─ Waveform                                                 │
│     └─ Add symptoms/activity                                    │
│          ↓                                                       │
│  10. User taps "Save & Done"                                    │
│          ↓                                                       │
│  11. Reading saved to local storage                             │
│          ↓                                                       │
│  12. Return to HomeScreen (updated)                             │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘


┌─────────────────────────────────────────────────────────────────┐
│                      DATA MODELS                                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  UserProfile                        ECGReading                  │
│  ├─ id                              ├─ id                       │
│  ├─ email                           ├─ userId                   │
│  ├─ name                            ├─ timestamp                │
│  ├─ age                             ├─ rawData[]                │
│  ├─ sex                             ├─ duration                 │
│  ├─ weight                          ├─ heartRate                │
│  ├─ knownConditions[]               ├─ hrv                      │
│  ├─ medications[]                   ├─ classification           │
│  ├─ createdAt                       ├─ signalQuality            │
│  └─ updatedAt                       ├─ intervals                │
│                                     │   ├─ prInterval           │
│                                     │   ├─ qrsDuration          │
│                                     │   ├─ qtInterval           │
│                                     │   └─ qtcInterval          │
│                                     ├─ riskScore                │
│                                     ├─ detectedAnomalies[]      │
│                                     ├─ symptoms[]               │
│                                     ├─ activity                 │
│                                     └─ notes                    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘


┌─────────────────────────────────────────────────────────────────┐
│                    STATE MANAGEMENT                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Provider (BLEService)                                          │
│     ↓                                                            │
│  BLEConnectionState                                             │
│     ├─ disconnected                                             │
│     ├─ scanning                                                 │
│     ├─ connecting                                               │
│     ├─ connected                                                │
│     └─ error                                                    │
│                                                                  │
│  StreamControllers                                              │
│     ├─ ecgDataStream → Recording Screen                         │
│     └─ signalQualityStream → UI Indicator                       │
│                                                                  │
│  Local State (StatefulWidget)                                   │
│     ├─ Form states                                              │
│     ├─ UI toggles                                               │
│     └─ Temporary data                                           │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘


┌─────────────────────────────────────────────────────────────────┐
│                    FILE STRUCTURE                                │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  lib/                                                           │
│  ├── main.dart                  (Entry point)                   │
│  ├── models/                                                    │
│  │   ├── user_profile.dart                                      │
│  │   └── ecg_reading.dart                                       │
│  ├── services/                                                  │
│  │   ├── ble_service.dart       (Singleton)                     │
│  │   ├── ai_analysis_service.dart                               │
│  │   ├── storage_service.dart                                   │
│  │   └── pdf_export_service.dart                                │
│  ├── screens/                                                   │
│  │   ├── login_screen.dart                                      │
│  │   ├── onboarding_screen.dart                                 │
│  │   ├── home_screen.dart                                       │
│  │   ├── recording_screen.dart                                  │
│  │   ├── results_screen.dart                                    │
│  │   ├── reading_detail_screen.dart                             │
│  │   └── profile_screen.dart                                    │
│  ├── widgets/                                                   │
│  │   └── ecg_waveform_painter.dart                              │
│  └── utils/                                                     │
│      ├── constants.dart                                         │
│      └── theme.dart                                             │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘


┌─────────────────────────────────────────────────────────────────┐
│                  KEY TECHNOLOGIES                                │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  • Flutter 3.9.2+        • Material Design 3                    │
│  • Dart 3.9.2+           • Provider State Management            │
│  • flutter_blue_plus     • BLE Communication                    │
│  • fl_chart              • Interactive Charts                   │
│  • syncfusion_charts     • Advanced Visualizations              │
│  • shared_preferences    • Local Storage                        │
│  • pdf + printing        • PDF Generation                       │
│  • share_plus            • Cross-platform Sharing               │
│  • permission_handler    • Runtime Permissions                  │
│  • google_fonts          • Custom Typography                    │
│  • intl                  • Date/Time Formatting                 │
│  • uuid                  • Unique ID Generation                 │
│  • equatable             • Value Equality                       │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘


┌─────────────────────────────────────────────────────────────────┐
│                  FEATURE HIGHLIGHTS                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ✅ Real-time ECG waveform visualization                        │
│  ✅ 8+ rhythm classifications                                   │
│  ✅ AI-powered heart rate analysis                              │
│  ✅ Heart Rate Variability (HRV) calculation                    │
│  ✅ ECG interval measurements (PR, QRS, QT, QTc)                │
│  ✅ Signal quality monitoring                                   │
│  ✅ Risk score assessment                                       │
│  ✅ Symptom and activity logging                                │
│  ✅ Clinical-grade PDF reports                                  │
│  ✅ Interactive trend charts                                    │
│  ✅ BLE device management (BT05)                                │
│  ✅ Offline-first architecture                                  │
│  ✅ Material Design 3 UI                                        │
│  ✅ Professional theming                                        │
│  ✅ Comprehensive error handling                                │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```
