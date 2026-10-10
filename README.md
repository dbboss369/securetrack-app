# SecureTrack

Flutter mobile app for monitoring vaccine shipments in the SecureTrack
blockchain-enabled IoT tracking system. It talks to the SecureTrack backend API
for authentication and shipment data.

## Features

- Email/password login and signup
- Role-based shipment views:
  - **hospital**: shipments whose destination matches the user's organization
  - **manufacturer**: shipments made by the user's organization
  - **admin**: all shipments
  - any other role, or a missing organization, sees no shipments
- Dashboard with active, delivered and total shipment counts
- Shipment list with search and status filter
- Shipment detail with current temperature checked against the 2–8°C
  cold-chain range, a temperature history (newest 10 readings plus a count of
  out-of-range readings) and pull-to-refresh
- Login token kept in the Android Keystore / iOS Keychain; the app returns to
  the login screen when the server rejects an expired token

> Role filtering happens in the app only. The backend must enforce the same
> rules, since anyone with a valid token can call the API directly.

## Requirements

- Flutter SDK with Dart 3.5.4 or newer (last tested with Flutter 3.47.7)
- Android minSdk 24 (required by `flutter_secure_storage`)

## Getting started

```sh
flutter pub get
flutter run
```

### Backend URL

The app uses `https://securetrack-backend-5xlv.onrender.com` by default.
To point it at another backend:

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000
```

Use the same flag with `flutter build`.

## Building the APK

```sh
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.
The Android application ID is `com.securetrack.app`.

### Signing

Release builds are signed with the keystore described in
`android/key.properties`, which is git-ignored:

```properties
storePassword=<keystore password>
keyPassword=<key password>
keyAlias=<key alias>
storeFile=<path to .jks, relative to android/app>
```

Without this file, release builds fall back to the debug key so the project
still builds on a fresh clone. Sign every release with the same keystore:
Android won't install an update over an existing install that was signed with
a different key.

## Tests

```sh
flutter test
flutter analyze
```

Tests use mock HTTP and storage, so they don't need the backend or a device.

## Project structure

```
lib/
  main.dart        App entry, splash screen, session-expiry handling
  models/          Shipment, Telemetry and User models
  pages/           Login, signup, home, shipment list and detail screens
  providers/       ShipmentProvider: loads, filters and counts shipments
  services/        ApiService (HTTP) and AuthService (saved session)
  widgets/         Shared shipment card and status styling
test/              Unit and widget tests
```

## Platform notes

- **Windows desktop:** building with plugins needs Windows Developer Mode
  (`start ms-settings:developers`).
- **macOS:** secure storage needs the Keychain Sharing capability and a
  signing team set in Xcode.
