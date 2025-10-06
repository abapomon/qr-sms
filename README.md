# Trybe Co-Living QR SMS Broadcaster 📱

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://developer.android.com)

A powerful, ultra-simple Flutter application that scans QR codes and instantly broadcasts SMS messages to all contacts. Designed for Trybe Co-Living community messaging with automatic geolocation integration.

## ✨ Features

### 🎯 **Core Functionality**
- **QR Code Scanning**: Fast, reliable QR code detection using device camera
- **Auto-SMS Broadcasting**: Instantly sends messages to all contacts after QR scan
- **Real Geolocation**: Automatically includes current location in messages
- **Contact Management**: Easy contact import and management
- **Dual-SIM Support**: Automatic SIM detection and selection for Android devices

### 🚀 **Ultra-Simple Workflow**
1. **Scan QR Code** → Messages are auto-sent to all contacts
2. **View Success Screen** → Confirmation with recipient count
3. **Return to Home** → Ready for next scan

### 🔐 **Privacy & Permissions**
- **Runtime Permission Management**: Requests only necessary permissions
- **Offline Capability**: Core SMS functionality works without internet
- **Secure**: No data stored externally, all processing local

### 🎨 **User Experience**
- **Material 3 Design**: Modern, clean interface
- **Trybe Co-Living Branding**: Custom logo and theme integration
- **Loading States**: Clear feedback during operations
- **Error Handling**: Informative error messages and recovery options

## 🛠️ Technical Specifications

### **Built With**
- **Framework**: Flutter 3.9.0+
- **Language**: Dart 3.0+
- **State Management**: Riverpod 2.6.1
- **Navigation**: GoRouter 12.1.3
- **QR Scanning**: Mobile Scanner 3.5.7
- **Location Services**: Geolocator 10.1.1 + Geocoding 2.2.2
- **Permissions**: Permission Handler 11.4.0
- **Contacts**: Flutter Contacts 1.1.7
- **UI**: Google Fonts 6.1.0

### **Architecture**
```
lib/
├── core/                    # Core utilities and services
│   ├── services/           # Native SMS, Location services
│   ├── theme/             # App theme and styling
│   └── utils/             # Validators, permissions
├── features/              # Feature-based modules
│   ├── controllers/       # App state management
│   ├── home/             # Home screen
│   ├── qr_scan/          # QR scanning functionality
│   ├── message/          # Message preview and sending
│   ├── contacts/         # Contact management
│   └── recipients/       # Recipient selection
├── widgets/              # Reusable UI components
└── main.dart            # App entry point
```

## 🚀 Getting Started

### **Prerequisites**
- Flutter SDK 3.9.0 or higher
- Dart 3.0 or higher
- Android Studio / VS Code
- Android device/emulator (API level 24+)

### **Installation**

1. **Clone the repository**
   ```bash
   git clone https://github.com/abapomon/qr-sms.git
   cd qr-sms
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure app signing** (for release builds)
   ```bash
   # Update android/app/build.gradle.kts with your signing config
   ```

4. **Run the app**
   ```bash
   # Debug mode
   flutter run

   # Release mode
   flutter run --release
   ```

### **Building for Production**

```bash
# Clean previous builds
flutter clean

# Get dependencies
flutter pub get

# Build APK
flutter build apk --release

# Build App Bundle (for Play Store)
flutter build appbundle --release
```

**Output locations:**
- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab`

## 📋 Permissions Required

The app requires the following Android permissions:

| Permission | Purpose | When Requested |
|------------|---------|----------------|
| `CAMERA` | QR code scanning | When opening scanner |
| `SEND_SMS` | Message broadcasting | At app startup |
| `READ_CONTACTS` | Contact loading | At app startup |
| `READ_PHONE_STATE` | Dual-SIM detection | When needed |
| `ACCESS_FINE_LOCATION` | Current location | When scanning QR |
| `ACCESS_COARSE_LOCATION` | Fallback location | When scanning QR |
| `INTERNET` | Address geocoding | Optional |

## 🏗️ Configuration

### **App Branding**
Update the following files for custom branding:
- `android/app/src/main/AndroidManifest.xml` - App name
- `android/app/src/main/res/` - App icons
- `lib/core/theme/app_theme.dart` - Colors and styling

### **Package Name**
Update package name in:
- `android/app/build.gradle.kts` - `applicationId`
- `android/app/src/main/AndroidManifest.xml` - Package attribute

### **App Version**
Update version in:
- `pubspec.yaml` - `version` field
- `android/app/build.gradle.kts` - `versionCode` and `versionName`

## 🔧 Development

### **Code Structure**
The app follows Clean Architecture principles with feature-based organization:

- **Core Layer**: Utilities, services, and shared components
- **Feature Layer**: Independent modules with their own data, domain, and presentation layers
- **Widget Layer**: Reusable UI components

### **State Management**
Uses Riverpod for reactive state management:
- `AppController`: Main app state (message, recipients, loading)
- `ContactProvider`: Contact loading and management
- `ThemeMode`: Light/dark theme switching

### **Native Integration**
Custom Kotlin plugin for SMS functionality:
- `SmsPlugin.kt`: Native SMS sending with dual-SIM support
- `NativeSmsService.dart`: Dart interface for native SMS operations

### **Testing**
```bash
# Run unit tests
flutter test

# Run integration tests
flutter test integration_test/
```

## 📦 Dependencies

### **Core Dependencies**
```yaml
flutter_riverpod: ^2.6.1      # State management
go_router: ^12.1.3            # Navigation
mobile_scanner: ^3.5.7        # QR code scanning
flutter_contacts: ^1.1.7      # Contact access
permission_handler: ^11.4.0   # Runtime permissions
geolocator: ^10.1.1          # GPS location
geocoding: ^2.2.2            # Address lookup
google_fonts: ^6.1.0         # Typography
shared_preferences: ^2.2.2   # Local storage
url_launcher: ^6.2.2         # URL handling
```

### **Development Dependencies**
```yaml
flutter_test: ^3.9.0         # Testing framework
flutter_lints: ^3.0.2        # Code analysis
flutter_launcher_icons: ^0.13.1  # Icon generation
```

## 🤝 Contributing

We welcome contributions! Please follow these steps:

1. **Fork the repository**
2. **Create a feature branch**
   ```bash
   git checkout -b feature/amazing-feature
   ```
3. **Commit your changes**
   ```bash
   git commit -m 'Add amazing feature'
   ```
4. **Push to the branch**
   ```bash
   git push origin feature/amazing-feature
   ```
5. **Open a Pull Request**

### **Development Guidelines**
- Follow Flutter/Dart conventions
- Write tests for new features
- Update documentation as needed
- Ensure all tests pass before submitting

## 🐛 Known Issues & Limitations

- **iOS Support**: Currently Android-only (native SMS plugin needs iOS implementation)
- **WhatsApp Integration**: Planned for future release
- **Message History**: No message history storage (by design for privacy)
- **Bulk Operations**: Limited to device SMS rate limits

## 🔮 Roadmap

### **Version 2.0 (Planned)**
- [ ] iOS support with native Swift SMS plugin
- [ ] WhatsApp message broadcasting
- [ ] Message templates and customization
- [ ] Contact groups and filtering
- [ ] Delivery status tracking
- [ ] Dark mode improvements

### **Version 3.0 (Future)**
- [ ] Cloud contact synchronization
- [ ] Multi-language support
- [ ] Analytics and usage insights
- [ ] Advanced QR code generation
- [ ] Integration with other messaging platforms

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🏢 About Trybe Co-Living

Trybe Co-Living is a modern community living solution that brings people together through shared spaces and experiences. This QR SMS broadcaster app is designed to facilitate quick, efficient community communication.

**Contact**: [Trybe Co-Living](https://trybe-coliving.com)

## 🙏 Acknowledgments

- Flutter team for the amazing framework
- Mobile Scanner plugin contributors
- Geolocator plugin developers
- Riverpod for excellent state management
- Material Design team for UI guidelines

---

## 📞 Support

For support, feature requests, or bug reports:

- **Issues**: [GitHub Issues](https://github.com/abapomon/qr-sms/issues)
- **Discussions**: [GitHub Discussions](https://github.com/abapomon/qr-sms/discussions)
- **Email**: support@trybe-coliving.com

---

<div align="center">

**Made with ❤️ for the Trybe Co-Living Community**

[🌟 Star this repo](https://github.com/abapomon/qr-sms) | [🐛 Report Bug](https://github.com/abapomon/qr-sms/issues) | [✨ Request Feature](https://github.com/abapomon/qr-sms/issues)

</div>
