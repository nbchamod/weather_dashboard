# Weather Dashboard

A Flutter weather application that provides real-time weather information and forecasts.

## Prerequisites

Before running this project, make sure you have the following installed:

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.0 or later)
- [Dart SDK](https://dart.dev/get-dart) (included with Flutter)
- An IDE with Flutter support:
  - [Visual Studio Code](https://code.visualstudio.com/) with Flutter extension
  - [Android Studio](https://developer.android.com/studio) with Flutter plugin
  - [IntelliJ IDEA](https://www.jetbrains.com/idea/) with Flutter plugin

For mobile development:
- **Android**: [Android Studio](https://developer.android.com/studio) with Android SDK
- **iOS**: [Xcode](https://developer.apple.com/xcode/) (macOS only)

## Getting Started

### 1. Clone the Repository

```bash
git clone https://github.com/nbchamod/weather_dashboard.git
cd weather_dashboard
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Run the Application

#### For Development (Debug Mode)
```bash
flutter run
```

#### For Specific Platforms
```bash
# Android
flutter run -d android

# iOS (macOS only)
flutter run -d ios

# Web
flutter run -d web

# Windows
flutter run -d windows

# macOS
flutter run -d macos

# Linux
flutter run -d linux
```

#### For Release Build
```bash
# Android APK
flutter build apk --release

# iOS (macOS only)
flutter build ios --release

# Web
flutter build web --release

# Windows
flutter build windows --release
```

### 4. Running Tests

```bash
# Run all tests
flutter test

# Run tests with coverage
flutter test --coverage
```

## Project Structure

```
lib/
├── main.dart              # Application entry point
├── models/               # Data models
│   └── weather_model.dart
└── services/            # Business logic and API services
    └── weather_service.dart
```

## Features

- Real-time weather data
- Weather forecasts
- Location-based weather information
- Responsive design for multiple platforms

## Development

### Code Formatting
```bash
dart format .
```

### Code Analysis
```bash
flutter analyze
```

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Dart Documentation](https://dart.dev/guides)
- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)
