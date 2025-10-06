import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/services/native_sms_service.dart';
import '../../../core/services/sms_batch_service.dart';

/// Service for handling message sending operations
class MessageService {
  /// Checks if WhatsApp is installed and available
  Future<bool> isWhatsAppAvailable() async {
    final whatsappUri = Uri.parse('whatsapp://send');
    return await canLaunchUrl(whatsappUri);
  }

  /// Checks if SMS is available on the device
  Future<bool> isSMSAvailable() async {
    final smsUri = Uri.parse('sms:');
    return await canLaunchUrl(smsUri);
  }

  /// Sends a message via SMS to a single recipient using native SMS
  Future<MessageSendResult> sendSMSMessage({
    required String phoneNumber,
    required String message,
    SimInfo? selectedSim,
  }) async {
    try {
      // Check and request SMS permission using native service
      final hasPermission = await NativeSmsService.checkSMSPermission();
      if (!hasPermission) {
        final granted = await NativeSmsService.requestSMSPermission();
        if (!granted) {
          return MessageSendResult.error('SMS permission is required to send messages');
        }
      }

      // Send SMS directly using native SMS service
      final result = await NativeSmsService.sendSMS(
        phoneNumber: phoneNumber,
        message: message,
        simSlot: selectedSim?.slot,
      );

      if (result.isSuccess) {
        return MessageSendResult.success();
      } else {
        return MessageSendResult.error('Failed to send SMS: ${result.message}');
      }
    } catch (e) {
      return MessageSendResult.error('SMS sending failed: ${e.toString()}');
    }
  }

  /// Sends a message via WhatsApp to a single recipient
  Future<MessageSendResult> sendWhatsApp({
    required String phoneNumber,
    required String message,
  }) async {
    try {
      // Remove any non-digit characters except +
      final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
      
      final whatsappUri = Uri(
        scheme: 'https',
        host: 'wa.me',
        path: '/$cleanNumber',
        queryParameters: {
          'text': message,
        },
      );

      final canLaunch = await canLaunchUrl(whatsappUri);
      if (!canLaunch) {
        return MessageSendResult.error('WhatsApp not available on this device');
      }

      final launched = await launchUrl(
        whatsappUri,
        mode: LaunchMode.externalApplication,
      );
      
      if (!launched) {
        return MessageSendResult.error('Failed to launch WhatsApp');
      }

      return MessageSendResult.success();
    } catch (e) {
      return MessageSendResult.error('WhatsApp sending failed: ${e.toString()}');
    }
  }

  /// Sends messages to multiple recipients via SMS with enhanced status tracking
  Future<BatchSendResult> sendSMSBatch({
    required List<String> phoneNumbers,
    required String message,
    SimInfo? selectedSim,
    Duration? delayBetweenSends,
    Function(int current, int total, String phoneNumber, bool success)? onProgress,
  }) async {
    // Use our enhanced batch service
    final batchResult = await SmsBatchService.sendBatchSMS(
      phoneNumbers: phoneNumbers,
      message: message,
      selectedSim: selectedSim,
      onProgress: onProgress,
    );

    // Convert to existing result format for compatibility
    final results = <String, MessageSendResult>{};
    for (final entry in batchResult.results.entries) {
      final recipientResult = entry.value;
      results[entry.key] = recipientResult.success
          ? MessageSendResult.success()
          : MessageSendResult.error(recipientResult.error ?? 'Failed to send');
    }

    return BatchSendResult(
      results: results,
      successCount: batchResult.successCount,
      failureCount: batchResult.failureCount,
      totalCount: batchResult.totalCount,
    );
  }

  /// Sends messages to multiple recipients via WhatsApp
  Future<BatchSendResult> sendWhatsAppBatch({
    required List<String> phoneNumbers,
    required String message,
    Duration? delayBetweenSends,
  }) async {
    final results = <String, MessageSendResult>{};
    int successCount = 0;
    int failureCount = 0;

    for (final phoneNumber in phoneNumbers) {
      final result = await sendWhatsApp(
        phoneNumber: phoneNumber,
        message: message,
      );

      results[phoneNumber] = result;
      
      if (result.isSuccess) {
        successCount++;
      } else {
        failureCount++;
      }

      // Add delay between sends
      if (delayBetweenSends != null && 
          phoneNumber != phoneNumbers.last) {
        await Future.delayed(delayBetweenSends);
      }
    }

    return BatchSendResult(
      results: results,
      successCount: successCount,
      failureCount: failureCount,
      totalCount: phoneNumbers.length,
    );
  }

  /// Checks if SMS permission is granted (Android only)
  Future<bool> hasSMSPermission() async {
    final status = await Permission.sms.status;
    return status.isGranted;
  }

  /// Requests SMS permission (Android only)
  Future<bool> requestSMSPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  /// Gets appropriate delay between message sends based on method
  Duration getRecommendedDelay(MessageMethod method) {
    switch (method) {
      case MessageMethod.sms:
        return const Duration(milliseconds: 500);
      case MessageMethod.whatsapp:
        return const Duration(milliseconds: 1000);
    }
  }
}

/// Result of a single message send operation
class MessageSendResult {
  final bool isSuccess;
  final String? errorMessage;

  MessageSendResult._({
    required this.isSuccess,
    this.errorMessage,
  });

  factory MessageSendResult.success() {
    return MessageSendResult._(isSuccess: true);
  }

  factory MessageSendResult.error(String message) {
    return MessageSendResult._(
      isSuccess: false,
      errorMessage: message,
    );
  }
}

/// Result of a batch message send operation
class BatchSendResult {
  final Map<String, MessageSendResult> results;
  final int successCount;
  final int failureCount;
  final int totalCount;

  BatchSendResult({
    required this.results,
    required this.successCount,
    required this.failureCount,
    required this.totalCount,
  });

  bool get hasAnySuccess => successCount > 0;
  bool get hasAnyFailure => failureCount > 0;
  bool get allSucceeded => successCount == totalCount;
  bool get allFailed => failureCount == totalCount;

  double get successRate => totalCount > 0 ? successCount / totalCount : 0.0;

  String get summaryMessage {
    if (allSucceeded) {
      return 'All messages sent successfully ($successCount/$totalCount)';
    } else if (allFailed) {
      return 'All messages failed to send (0/$totalCount)';
    } else {
      return 'Partially sent: $successCount succeeded, $failureCount failed ($successCount/$totalCount)';
    }
  }
}

/// Available message sending methods
enum MessageMethod {
  sms,
  whatsapp,
}

/// Exception thrown when message operations fail
class MessageException implements Exception {
  final String message;
  
  MessageException(this.message);
  
  @override
  String toString() => 'MessageException: $message';
}