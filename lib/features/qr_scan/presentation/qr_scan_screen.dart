import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../data/qr_repository.dart';
import '../../controllers/app_controller.dart';
import '../../contacts/providers/contact_provider.dart';
import '../../../widgets/custom_button.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/native_sms_service.dart';

/// QR code scanning screen with camera integration
class QRScanScreen extends ConsumerStatefulWidget {
  const QRScanScreen({super.key});

  @override
  ConsumerState<QRScanScreen> createState() => _QRScanScreenState();
}

class _QRScanScreenState extends ConsumerState<QRScanScreen>
    with WidgetsBindingObserver {
  late final QRRepository _qrRepository;
  bool _hasScanned = false;
  bool _isFlashOn = false;
  bool _hasPermission = false;
  String? _permissionError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _qrRepository = QRRepository();
    _checkPermissionAndStartScanner();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _qrRepository.stopScanner();
    _qrRepository.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.resumed:
        if (_hasPermission && !_hasScanned) {
          _qrRepository.startScanner();
        }
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _qrRepository.stopScanner();
        break;
      case AppLifecycleState.inactive:
        // Do nothing
        break;
    }
  }

  Future<void> _checkPermissionAndStartScanner() async {
    try {
      final hasPermission = await _qrRepository.hasCameraPermission();
      
      if (!hasPermission) {
        final granted = await _qrRepository.requestCameraPermission();
        
        if (!granted) {
          final isPermanentlyDenied = 
              await _qrRepository.isCameraPermissionPermanentlyDenied();
          
          setState(() {
            _hasPermission = false;
            _permissionError = isPermanentlyDenied
                ? 'Camera permission permanently denied. Please enable it in settings.'
                : 'Camera permission is required to scan QR codes.';
          });
          return;
        }
      }

      setState(() {
        _hasPermission = true;
        _permissionError = null;
      });

      await _qrRepository.startScanner();
    } catch (e) {
      setState(() {
        _hasPermission = false;
        _permissionError = 'Failed to initialize camera: ${e.toString()}';
      });
    }
  }

  void _onQRCodeDetected(BarcodeCapture capture) async {
    if (_hasScanned) return;

    final result = _qrRepository.processQRCode(capture);
    
    if (result.isSuccess && result.data != null) {
      setState(() {
        _hasScanned = true;
      });

      // Add real location to QR message
      String messageWithLocation = result.data!;
      
      // Get real location
      final locationService = LocationService();
      final locationString = await locationService.getCurrentLocationString();
      if (locationString != null) {
        messageWithLocation = '$messageWithLocation\n\n$locationString';
      } else {
        messageWithLocation = '$messageWithLocation\n\n📍 Location: Unable to determine current location';
      }

      // Set the message with location in the app controller
      ref.read(appControllerProvider.notifier).setMessage(messageWithLocation);

      // Stop the scanner
      _qrRepository.stopScanner();

      // Load all contacts and navigate directly to preview
      _loadContactsAndNavigate();
    } else if (result.error != null) {
      _showErrorSnackBar(result.error!);
    }
  }

  Future<void> _loadContactsAndNavigate() async {
    try {
      // Load contacts
      final contactNotifier = ref.read(contactListProvider.notifier);
      await contactNotifier.loadContacts();
      
      final contactsAsync = ref.read(contactListProvider);
      final contacts = contactsAsync.asData?.value ?? [];

      if (mounted) {
        if (contacts.isNotEmpty) {
          // Set recipients and auto-send messages
          ref.read(appControllerProvider.notifier).setRecipientsFromContacts(contacts);
          await _autoSendMessages();
          
          // Navigate to success screen (replace current route to prevent back navigation issues)
          context.go('/preview');
        } else {
          // No contacts exist, show error and stay on current screen
          _showErrorSnackBar('No contacts found. Please add some contacts first.');
          setState(() {
            _hasScanned = false;
          });
          // Restart scanner
          _qrRepository.startScanner();
        }
      }
    } catch (e) {
      // Show error and reset scanner
      if (mounted) {
        _showErrorSnackBar('Failed to load contacts: ${e.toString()}');
        setState(() {
          _hasScanned = false;
        });
        _qrRepository.startScanner();
      }
    }
  }

  Future<void> _autoSendMessages() async {
    try {
      // First, check and request SMS permission
      final hasPermission = await NativeSmsService.checkSMSPermission();
      if (!hasPermission) {
        final granted = await NativeSmsService.requestSMSPermission();
        if (!granted) {
          _showErrorSnackBar('SMS permission is required to send messages');
          return;
        }
      }
      
      final appState = ref.read(appControllerProvider);
      
      // Get selected SIM or default to first available
      final availableSims = await NativeSmsService.getAvailableSims();
      final selectedSim = appState.selectedSim ?? (availableSims.isNotEmpty ? availableSims.first : null);
      
      if (selectedSim == null) {
        _showErrorSnackBar('No SIM card available for sending SMS');
        return;
      }
      
      // Send messages to all recipients
      for (final phoneNumber in appState.recipients) {
        try {
          await NativeSmsService.sendSMS(
            phoneNumber: phoneNumber,
            message: appState.messageText,
            simSlot: selectedSim.slot,
          );
          
          // Small delay between messages to avoid overwhelming the system
          await Future.delayed(const Duration(milliseconds: 100));
        } catch (e) {
          print('Failed to send SMS to $phoneNumber: $e');
          // Continue sending to other contacts even if one fails
        }
      }
      
      // Mark as successfully sent
      ref.read(appControllerProvider.notifier).setLoading(false);
      
    } catch (e) {
      _showErrorSnackBar('Failed to send messages: ${e.toString()}');
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  Future<void> _toggleFlashlight() async {
    try {
      await _qrRepository.toggleFlashlight();
      setState(() {
        _isFlashOn = !_isFlashOn;
      });
    } catch (e) {
      _showErrorSnackBar('Failed to toggle flashlight');
    }
  }

  Future<void> _switchCamera() async {
    try {
      await _qrRepository.switchCamera();
    } catch (e) {
      _showErrorSnackBar('Failed to switch camera');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_hasPermission) ...[
            IconButton(
              icon: Icon(_isFlashOn ? Icons.flash_off : Icons.flash_on),
              onPressed: _toggleFlashlight,
              tooltip: _isFlashOn ? 'Turn off flash' : 'Turn on flash',
            ),
            IconButton(
              icon: const Icon(Icons.flip_camera_ios),
              onPressed: _switchCamera,
              tooltip: 'Switch camera',
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          // Camera preview or permission error
          Expanded(
            child: _hasPermission
                ? _buildCameraView()
                : _buildPermissionError(),
          ),
          
          // Bottom controls
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: theme.colorScheme.outline.withOpacity(0.2),
                ),
              ),
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_hasPermission) ...[
                    Text(
                      'Point your camera at a QR code',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                  ],
                  

                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraView() {
    return Stack(
      children: [
        MobileScanner(
          controller: _qrRepository.scannerController,
          onDetect: _onQRCodeDetected,
        ),
        
        // Scanning overlay
        CustomPaint(
          painter: ScannerOverlayPainter(),
          child: Container(),
        ),
        
        // Scanning indicator
        if (!_hasScanned)
          const Center(
            child: Text(
              'Scanning...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w500,
                shadows: [
                  Shadow(
                    offset: Offset(0, 1),
                    blurRadius: 3,
                    color: Colors.black54,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPermissionError() {
    final theme = Theme.of(context);
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.camera_alt_outlined,
              size: 80,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 24),
            
            Text(
              'Camera Access Required',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            
            Text(
              _permissionError ?? 'Camera permission is required to scan QR codes.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            
            if (_permissionError?.contains('permanently denied') == true)
              CustomButton(
                text: 'Open Settings',
                onPressed: () async {
                  // await openAppSettings();
                },
                icon: Icons.settings,
                fullWidth: true,
              )
            else
              CustomButton(
                text: 'Grant Permission',
                onPressed: _checkPermissionAndStartScanner,
                icon: Icons.camera_alt,
                fullWidth: true,
              ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for the scanner overlay
class ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black54
      ..style = PaintingStyle.fill;

    // Calculate scanner area (centered square)
    final scannerSize = size.width * 0.7;
    final left = (size.width - scannerSize) / 2;
    final top = (size.height - scannerSize) / 2;
    final scannerRect = Rect.fromLTWH(left, top, scannerSize, scannerSize);

    // Draw overlay with cutout
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(scannerRect, const Radius.circular(12)))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, paint);

    // Draw scanner border
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawRRect(
      RRect.fromRectAndRadius(scannerRect, const Radius.circular(12)),
      borderPaint,
    );

    // Draw corner indicators
    final cornerPaint = Paint()
      ..color = Colors.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const cornerLength = 20.0;

    // Top-left corner
    canvas.drawLine(
      Offset(left, top + cornerLength),
      Offset(left, top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(left, top),
      Offset(left + cornerLength, top),
      cornerPaint,
    );

    // Top-right corner
    canvas.drawLine(
      Offset(left + scannerSize - cornerLength, top),
      Offset(left + scannerSize, top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(left + scannerSize, top),
      Offset(left + scannerSize, top + cornerLength),
      cornerPaint,
    );

    // Bottom-left corner
    canvas.drawLine(
      Offset(left, top + scannerSize - cornerLength),
      Offset(left, top + scannerSize),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(left, top + scannerSize),
      Offset(left + cornerLength, top + scannerSize),
      cornerPaint,
    );

    // Bottom-right corner
    canvas.drawLine(
      Offset(left + scannerSize - cornerLength, top + scannerSize),
      Offset(left + scannerSize, top + scannerSize),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(left + scannerSize, top + scannerSize),
      Offset(left + scannerSize, top + scannerSize - cornerLength),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}