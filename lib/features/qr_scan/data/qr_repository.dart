import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/utils/validators.dart';

/// Repository for handling QR code scanning operations
class QRRepository {
  late MobileScannerController _scannerController;
  
  /// Initializes the QR scanner controller
  QRRepository() {
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  /// Gets the scanner controller instance
  MobileScannerController get scannerController => _scannerController;

  /// Checks if camera permission is granted
  Future<bool> hasCameraPermission() async {
    return await Permission.camera.isGranted;
  }

  /// Requests camera permission
  Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  /// Checks if camera permission is permanently denied
  Future<bool> isCameraPermissionPermanentlyDenied() async {
    final status = await Permission.camera.status;
    return status.isPermanentlyDenied;
  }

  /// Processes a detected QR code
  QRScanResult processQRCode(BarcodeCapture capture) {
    final barcodes = capture.barcodes;
    
    if (barcodes.isEmpty) {
      return QRScanResult.error('No QR code detected');
    }

    final barcode = barcodes.first;
    final rawValue = barcode.rawValue;

    if (rawValue == null || rawValue.isEmpty) {
      return QRScanResult.error('QR code is empty');
    }

    // Validate the content
    final validation = Validators.validateQRContent(rawValue);
    if (validation != null) {
      return QRScanResult.error(validation);
    }

    return QRScanResult.success(rawValue);
  }

  /// Starts the scanner
  Future<void> startScanner() async {
    try {
      await _scannerController.start();
    } catch (e) {
      throw QRScanException('Failed to start scanner: ${e.toString()}');
    }
  }

  /// Stops the scanner
  Future<void> stopScanner() async {
    try {
      await _scannerController.stop();
    } catch (e) {
      // Ignore errors when stopping scanner
    }
  }

  /// Toggles the flashlight
  Future<void> toggleFlashlight() async {
    try {
      await _scannerController.toggleTorch();
    } catch (e) {
      throw QRScanException('Failed to toggle flashlight: ${e.toString()}');
    }
  }

  /// Switches camera (front/back)
  Future<void> switchCamera() async {
    try {
      await _scannerController.switchCamera();
    } catch (e) {
      throw QRScanException('Failed to switch camera: ${e.toString()}');
    }
  }

  /// Disposes of the scanner controller
  void dispose() {
    _scannerController.dispose();
  }
}

/// Result of a QR code scan operation
class QRScanResult {
  final bool isSuccess;
  final String? data;
  final String? error;

  QRScanResult._({
    required this.isSuccess,
    this.data,
    this.error,
  });

  /// Creates a successful scan result
  factory QRScanResult.success(String data) {
    return QRScanResult._(
      isSuccess: true,
      data: data,
    );
  }

  /// Creates an error scan result
  factory QRScanResult.error(String error) {
    return QRScanResult._(
      isSuccess: false,
      error: error,
    );
  }
}

/// Exception thrown when QR scanning operations fail
class QRScanException implements Exception {
  final String message;
  
  QRScanException(this.message);
  
  @override
  String toString() => 'QRScanException: $message';
}