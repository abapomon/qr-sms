import 'package:permission_handler/permission_handler.dart';

/// Handles runtime permissions for the Trybe Co-Living app
class PermissionUtils {
  /// Request camera permission for QR scanning
  static Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  /// Request contacts permission for contact selection
  static Future<bool> requestContactsPermission() async {
    final status = await Permission.contacts.request();
    return status.isGranted;
  }

  /// Request SMS permission (Android only)
  static Future<bool> requestSmsPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  /// Check if camera permission is granted
  static Future<bool> hasCameraPermission() async {
    final status = await Permission.camera.status;
    return status.isGranted;
  }

  /// Check if contacts permission is granted
  static Future<bool> hasContactsPermission() async {
    final status = await Permission.contacts.status;
    return status.isGranted;
  }

  /// Check if SMS permission is granted
  static Future<bool> hasSmsPermission() async {
    final status = await Permission.sms.status;
    return status.isGranted;
  }

  /// Check if camera permission is permanently denied
  static Future<bool> isCameraPermissionPermanentlyDenied() async {
    final status = await Permission.camera.status;
    return status.isPermanentlyDenied;
  }

  /// Check if contacts permission is permanently denied
  static Future<bool> isContactsPermissionPermanentlyDenied() async {
    final status = await Permission.contacts.status;
    return status.isPermanentlyDenied;
  }

  /// Open app settings for manual permission grant
  static Future<bool> openAppSettings() async {
    return await openAppSettings();
  }

  /// Request all necessary permissions at once
  static Future<Map<String, bool>> requestAllPermissions() async {
    final results = await [
      Permission.camera,
      Permission.contacts,
      Permission.sms,
    ].request();

    return {
      'camera': results[Permission.camera]?.isGranted ?? false,
      'contacts': results[Permission.contacts]?.isGranted ?? false,
      'sms': results[Permission.sms]?.isGranted ?? false,
    };
  }

  /// Get user-friendly permission status message
  static String getPermissionStatusMessage(Permission permission) {
    switch (permission) {
      case Permission.camera:
        return 'Camera access is required to scan QR codes';
      case Permission.contacts:
        return 'Contacts access is required to select recipients from your contacts';
      case Permission.sms:
        return 'SMS access is required to send messages';
      default:
        return 'Permission is required for this feature';
    }
  }

  /// Get permission denial explanation
  static String getPermissionDenialExplanation(Permission permission) {
    switch (permission) {
      case Permission.camera:
        return 'Without camera permission, you cannot scan QR codes. You can still manually enter message text.';
      case Permission.contacts:
        return 'Without contacts permission, you can still manually enter phone numbers.';
      case Permission.sms:
        return 'Without SMS permission, you can only send messages via WhatsApp.';
      default:
        return 'This permission is required for full app functionality.';
    }
  }
}