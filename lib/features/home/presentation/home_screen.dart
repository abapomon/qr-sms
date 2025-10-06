import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../contacts/providers/contact_provider.dart';
import '../../../widgets/custom_button.dart';
import '../../../core/services/native_sms_service.dart';

/// Home screen with QR scanning and contact management
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _hasCheckedPermissions = false;
  bool _isCheckingPermissions = false;

  @override
  void initState() {
    super.initState();
    _checkCriticalPermissions();
  }

  Future<void> _checkCriticalPermissions() async {
    if (_hasCheckedPermissions || _isCheckingPermissions) return;
    
    setState(() {
      _isCheckingPermissions = true;
    });
    
    try {
      // Check and request critical permissions
      await _requestSMSPermission();
      await _requestContactsPermission();
      await _requestLocationPermission();
      // Camera permission will be requested when QR scan is initiated
      
      setState(() {
        _hasCheckedPermissions = true;
        _isCheckingPermissions = false;
      });
    } catch (e) {
      setState(() {
        _isCheckingPermissions = false;
      });
      print('Error checking permissions: $e');
    }
  }

  Future<void> _requestSMSPermission() async {
    try {
      final hasPermission = await NativeSmsService.checkSMSPermission();
      if (!hasPermission) {
        final granted = await NativeSmsService.requestSMSPermission();
        if (!granted) {
          _showPermissionDialog(
            'SMS Permission Required',
            'SMS permission is needed to send messages. You can grant it later when scanning QR codes.',
          );
        }
      }
    } catch (e) {
      print('Error requesting SMS permission: $e');
    }
  }

  Future<void> _requestContactsPermission() async {
    try {
      final status = await Permission.contacts.status;
      if (!status.isGranted) {
        final result = await Permission.contacts.request();
        if (!result.isGranted) {
          _showPermissionDialog(
            'Contacts Permission Required',
            'Contacts permission is needed to load your contacts for messaging. You can grant it later in contact management.',
          );
        }
      }
    } catch (e) {
      print('Error requesting contacts permission: $e');
    }
  }

  Future<void> _requestLocationPermission() async {
    try {
      final status = await Permission.location.status;
      if (!status.isGranted) {
        final result = await Permission.location.request();
        if (!result.isGranted) {
          _showPermissionDialog(
            'Location Permission Required',
            'Location permission is needed to include your location in QR messages. This helps recipients know where the message originated.',
          );
        }
      }
    } catch (e) {
      print('Error requesting location permission: $e');
    }
  }

  void _showPermissionDialog(String title, String message) {
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              openAppSettings();
            },
            child: const Text('Settings'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trybe Co-Living'),
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
      ),
      body: SafeArea(
        child: _isCheckingPermissions 
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Setting up permissions...'),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Hero section with logo
              Container(
                height: 280,
                width: 120,
                margin: const EdgeInsets.symmetric(horizontal: 80),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.shadow.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo with error handling
                    Flexible(
                      flex: 3,
                      child: Image.asset(
                        'assets/images/trybe_logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.business,
                              size: 48,
                              color: theme.colorScheme.primary,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    Flexible(
                      child: Text(
                        'Trybe Co-Living',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    Flexible(
                      child: Text(
                        'QR Message Broadcasting',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              
              // Main description
              Text(
                'Scan QR codes and broadcast messages to all your contacts',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              
              Text(
                'Messages will include your current location automatically',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              
              // Primary action - QR Scan
              CustomButton(
                text: 'Scan QR Code',
                onPressed: () => context.push('/scan'),
                icon: Icons.qr_code_scanner,
                fullWidth: true,
                variant: ButtonVariant.primary,
              ),
              const SizedBox(height: 16),
              
              // Manage contacts action
              CustomButton(
                text: 'Manage Contacts',
                onPressed: () => context.push('/manage-contacts'),
                icon: Icons.contacts,
                fullWidth: true,
                variant: ButtonVariant.outlined,
              ),
              
              const SizedBox(height: 32),
              
              // Contact count info
              Consumer(
                builder: (context, ref, child) {
                  final contactsAsync = ref.watch(contactListProvider);
                  
                  return contactsAsync.when(
                    data: (contacts) => _buildStatusInfo(
                      context,
                      'Total Contacts',
                      '${contacts.length}',
                      contacts.isNotEmpty ? Icons.contacts : Icons.warning,
                      contacts.isNotEmpty 
                        ? theme.colorScheme.primary 
                        : theme.colorScheme.error,
                    ),
                    loading: () => _buildStatusInfo(
                      context,
                      'Loading Contacts',
                      '...',
                      Icons.hourglass_empty,
                      theme.colorScheme.primary,
                    ),
                    error: (error, _) => _buildStatusInfo(
                      context,
                      'Contact Error',
                      'Failed to load',
                      Icons.error,
                      theme.colorScheme.error,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusInfo(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}