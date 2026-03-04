# FocusMind - Execution Guide

## Prerequisites Check

Before running FocusMind, you need:

### 1. Flutter SDK
- **Download**: https://flutter.dev/docs/get-started/install/windows
- **Installation Steps**:
  1. Download Flutter SDK ZIP
  2. Extract to `C:\src\flutter` (or your preferred location)
  3. Add `C:\src\flutter\bin` to your PATH environment variable
  4. Restart terminal/command prompt

### 2. Android Studio (for Android development)
- **Download**: https://developer.android.com/studio
- **Required Components**:
  - Android SDK
  - Android SDK Platform-Tools
  - Android SDK Build-Tools
  - Android Emulator (or use physical device)

### 3. Verify Installation
```bash
flutter doctor
```
This command checks your environment and displays a report of Flutter installation status.

---

## Quick Start Guide

### Step 1: Install Flutter Dependencies

Open terminal in the project directory and run:

```bash
cd c:\Users\gugan\OneDrive\Desktop\smart_study_pattern
flutter pub get
```

This downloads all required packages from pubspec.yaml.

### Step 2: Check Connected Devices

```bash
flutter devices
```

This shows available devices (emulators or physical devices).

### Step 3: Run the App

**Option A: Run on Android Emulator**
```bash
flutter run
```

**Option B: Run on Physical Device**
1. Enable Developer Options on your Android phone
2. Enable USB Debugging
3. Connect via USB
4. Run: `flutter run`

**Option C: Build APK for Installation**
```bash
flutter build apk --release
```
APK will be in: `build/app/outputs/flutter-apk/app-release.apk`

---

## Troubleshooting

### Issue: "flutter: command not found"
**Solution**: Flutter SDK not installed or not in PATH
- Install Flutter SDK from flutter.dev
- Add Flutter bin directory to PATH

### Issue: "No devices found"
**Solution**: 
- Start Android Emulator from Android Studio
- Or connect physical device with USB debugging enabled

### Issue: "Gradle build failed"
**Solution**:
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter run
```

### Issue: "SDK location not found"
**Solution**: Create `android/local.properties`:
```properties
sdk.dir=C:\\Users\\YOUR_USERNAME\\AppData\\Local\\Android\\Sdk
flutter.sdk=C:\\src\\flutter
```

---

## Testing Without Flutter SDK

If you don't have Flutter installed yet, you can:

### 1. Review the Code
- Explore the project structure
- Read through the implementation
- Check the architecture

### 2. Install Flutter SDK First
Follow the official guide: https://docs.flutter.dev/get-started/install/windows

### 3. Use Online Flutter IDE (Limited)
- DartPad: https://dartpad.dev (for testing Dart code only)
- Note: Full app requires local Flutter SDK

---

## First Run Checklist

Once Flutter is installed:

- [ ] Run `flutter doctor` to verify setup
- [ ] Run `flutter pub get` to install dependencies
- [ ] Start Android emulator or connect device
- [ ] Run `flutter run` to launch app
- [ ] Grant usage stats permission when prompted
- [ ] Test study session creation
- [ ] Check dashboard displays correctly

---

## Important Notes

### Permissions
On first run, the app will need:
1. **Usage Stats Permission**: 
   - App will open Settings automatically
   - Navigate to "Usage access"
   - Enable permission for FocusMind

2. **Notification Permission**: 
   - Android 13+ will prompt automatically
   - Allow notifications for study reminders

### ML Models
The app currently uses the Focus Index calculator. To enable full ML features:
1. Train models using Python scripts in `ml-models/`
2. Place `.tflite` files in `assets/models/`
3. Rebuild the app

---

## Development Commands

### Hot Reload (during development)
Press `r` in terminal while app is running

### Hot Restart
Press `R` in terminal

### View Logs
```bash
flutter logs
```

### Run with Verbose Output
```bash
flutter run -v
```

### Build for Release
```bash
flutter build apk --release
flutter build appbundle --release  # For Play Store
```

---

## Next Steps After Installation

1. **Test Core Features**:
   - Create a study session
   - Monitor app switches
   - View analytics dashboard
   - Customize settings

2. **Train ML Models**:
   ```bash
   cd ml-models
   pip install -r requirements.txt
   python generate_synthetic_data.py
   ```

3. **Customize**:
   - Modify app classifications
   - Adjust study durations
   - Configure notifications

---

## Need Help?

- **Flutter Documentation**: https://docs.flutter.dev
- **Flutter Community**: https://flutter.dev/community
- **Stack Overflow**: Tag questions with `flutter`

---

## Quick Command Reference

```bash
# Install dependencies
flutter pub get

# Run app
flutter run

# Build APK
flutter build apk

# Clean build
flutter clean

# Check environment
flutter doctor

# List devices
flutter devices

# Analyze code
flutter analyze
```
