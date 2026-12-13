# Taskora — Google Play Store & Apple App Store Release Guide

## 1. Google Play Store (Android)

### What Is Already Configured
- **Application ID:** `com.taskora.app.taskora` (`android/app/build.gradle.kts`)
- **App Name & Permissions:** `Taskora`, `INTERNET`, `ACCESS_NETWORK_STATE`, `usesCleartextTraffic="false"`, WhatsApp/HTTPS `<queries>` (`android/app/src/main/AndroidManifest.xml`)
- **App Icons & Splash:** Branded Taskora `#090909` / `#C5F45B` launcher icons (`mipmap-mdpi`..`xxxhdpi`) and dark splash screen (`launch_background.xml`)
- **Release Signing & Minification:** Upload keystore (`android/upload-keystore.jks`), `android/key.properties`, R8 minification & resource shrinking (`android/app/proguard-rules.pro`)
- **Store Compliance:** In-app **Terms & Privacy Policy** viewer and in-app **Delete account** flow (`Settings → Privacy & data`)

> **IMPORTANT — Back up your keystore:** Keep `android/upload-keystore.jks` and `android/key.properties` backed up securely (outside Git; both are `.gitignore`d). Google Play requires the same upload key for all future updates.

### Upload Steps (Play Console)
1. Build the signed App Bundle:
   ```powershell
   flutter build appbundle --release
   ```
   Output: `build/app/outputs/bundle/release/app-release.aab`
2. In **Google Play Console → Create app → Production / Internal testing**, upload `app-release.aab`.
3. Complete **App content** (Privacy policy URL, Data safety form matching Supabase Auth/DB storage, Account deletion confirmation).

---

## 2. Apple App Store (iOS)

### What Is Already Configured
- **iOS Runner (`ios/`):** Bundle ID `com.taskora.app.taskora`, `CFBundleDisplayName` = `Taskora`
- **App Store Icons:** Full opaque 24-bit `AppIcon.appiconset` including `1024x1024` (`Icon-App-1024x1024@1x.png`)
- **`Info.plist` Compliance:**
  - `ITSAppUsesNonExemptEncryption = false`
  - Required privacy strings (`NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSCameraUsageDescription`, `NSFaceIDUsageDescription`)
  - Deep-link URL scheme `taskora://` and `whatsapp` in `LSApplicationQueriesSchemes`

### Archive & Upload Steps (Requires macOS + Xcode or Cloud Mac CI)
Windows cannot run `xcodebuild` directly. To produce and upload the signed `.ipa`:
1. On a Mac with Xcode (or via Codemagic / GitHub Actions `macos-latest`):
   ```bash
   cd flutter_app
   flutter pub get
   cd ios && pod install && cd ..
   flutter build ipa --release
   ```
2. Open `build/ios/archive/Runner.xcarchive` in Xcode Organizer (or use **Transporter** / `xcrun altool`) to upload to **App Store Connect**, then submit for review.
