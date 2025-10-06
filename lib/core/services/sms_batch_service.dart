import '../../../core/services/native_sms_service.dart';
import 'dart:developer' as developer;

/// Enhanced SMS batch service with per-recipient status tracking
class SmsBatchService {
  /// Send SMS to multiple recipients with status tracking
  static Future<SmsBatchResult> sendBatchSMS({
    required List<String> phoneNumbers,
    required String message,
    SimInfo? selectedSim,
    Function(int current, int total, String phoneNumber, bool success)? onProgress,
  }) async {
    developer.log('🚀 Starting batch SMS send...', name: 'SmsBatchService');
    developer.log('📊 Recipients: ${phoneNumbers.length}, SIM: ${selectedSim?.description ?? "Default"}, Message Length: ${message.length}', name: 'SmsBatchService');
    
    final results = <String, SmsRecipientResult>{};
    int successCount = 0;
    int failureCount = 0;

    // Validate message length (Android SMS limit is ~160 chars per segment)
    if (message.length > 500) {
      developer.log('❌ Message too long: ${message.length} characters', name: 'SmsBatchService');
      return SmsBatchResult(
        results: {},
        successCount: 0,
        failureCount: phoneNumbers.length,
        totalCount: phoneNumbers.length,
        error: 'Message exceeds 500 character limit',
      );
    }

    // Validate recipient count
    if (phoneNumbers.length > 50) {
      developer.log('❌ Too many recipients: ${phoneNumbers.length}', name: 'SmsBatchService');
      return SmsBatchResult(
        results: {},
        successCount: 0,
        failureCount: phoneNumbers.length,
        totalCount: phoneNumbers.length,
        error: 'Cannot send to more than 50 recipients at once',
      );
    }

    // Check SMS permission once before starting
    developer.log('🔐 Checking SMS permissions...', name: 'SmsBatchService');
    final hasPermission = await NativeSmsService.checkSMSPermission();
    if (!hasPermission) {
      developer.log('🔐 Requesting SMS permission...', name: 'SmsBatchService');
      final granted = await NativeSmsService.requestSMSPermission();
      if (!granted) {
        developer.log('❌ SMS permission denied', name: 'SmsBatchService');
        // Create failed results for all recipients
        for (final phoneNumber in phoneNumbers) {
          results[phoneNumber] = SmsRecipientResult(
            phoneNumber: phoneNumber,
            success: false,
            error: 'SMS permission denied',
            timestamp: DateTime.now(),
          );
        }
        return SmsBatchResult(
          results: results,
          successCount: 0,
          failureCount: phoneNumbers.length,
          totalCount: phoneNumbers.length,
          error: 'SMS permission required',
        );
      }
    }
    developer.log('✅ SMS permission granted', name: 'SmsBatchService');

    // Send SMS to each recipient
    developer.log('📤 Starting to send to ${phoneNumbers.length} recipients...', name: 'SmsBatchService');
    for (int i = 0; i < phoneNumbers.length; i++) {
      final phoneNumber = phoneNumbers[i];
      final startTime = DateTime.now();
      
      developer.log('📱 Sending ${i + 1}/${phoneNumbers.length} to $phoneNumber via ${selectedSim?.description ?? "Default SIM"}...', name: 'SmsBatchService');
      
      try {
        final result = await NativeSmsService.sendSMS(
          phoneNumber: phoneNumber,
          message: message,
          simSlot: selectedSim?.slot,
        );

        final recipientResult = SmsRecipientResult(
          phoneNumber: phoneNumber,
          success: result.isSuccess,
          error: result.isSuccess ? null : result.message,
          timestamp: DateTime.now(),
          duration: DateTime.now().difference(startTime),
        );

        results[phoneNumber] = recipientResult;

        if (result.isSuccess) {
          successCount++;
          developer.log('✅ SMS ${i + 1}/${phoneNumbers.length} sent successfully to $phoneNumber', name: 'SmsBatchService');
        } else {
          failureCount++;
          developer.log('❌ SMS ${i + 1}/${phoneNumbers.length} failed to $phoneNumber: ${result.message}', name: 'SmsBatchService');
        }

        // Report progress
        onProgress?.call(i + 1, phoneNumbers.length, phoneNumber, result.isSuccess);

        // Add delay between SMS sends to avoid overwhelming the system
        if (i < phoneNumbers.length - 1) {
          developer.log('⏸️ Waiting 1 second before next SMS...', name: 'SmsBatchService');
          await Future.delayed(const Duration(milliseconds: 1000));
        }
      } catch (e) {
        developer.log('❌ Exception sending SMS ${i + 1}/${phoneNumbers.length} to $phoneNumber: $e', name: 'SmsBatchService');
        final recipientResult = SmsRecipientResult(
          phoneNumber: phoneNumber,
          success: false,
          error: e.toString(),
          timestamp: DateTime.now(),
          duration: DateTime.now().difference(startTime),
        );

        results[phoneNumber] = recipientResult;
        failureCount++;

        // Report progress
        onProgress?.call(i + 1, phoneNumbers.length, phoneNumber, false);
      }
    }

    final batchResult = SmsBatchResult(
      results: results,
      successCount: successCount,
      failureCount: failureCount,
      totalCount: phoneNumbers.length,
    );
    
    developer.log('🏁 Batch SMS complete: ${batchResult.summaryMessage}', name: 'SmsBatchService');
    return batchResult;
  }
}

/// Result of batch SMS operation
class SmsBatchResult {
  final Map<String, SmsRecipientResult> results;
  final int successCount;
  final int failureCount;
  final int totalCount;
  final String? error;

  SmsBatchResult({
    required this.results,
    required this.successCount,
    required this.failureCount,
    required this.totalCount,
    this.error,
  });

  bool get hasAnySuccess => successCount > 0;
  bool get hasAnyFailure => failureCount > 0;
  bool get allSucceeded => successCount == totalCount;
  bool get allFailed => failureCount == totalCount;
  double get successRate => totalCount > 0 ? successCount / totalCount : 0.0;

  String get summaryMessage {
    if (error != null) {
      return 'Batch failed: $error';
    } else if (allSucceeded) {
      return 'All messages sent successfully ($successCount/$totalCount)';
    } else if (allFailed) {
      return 'All messages failed to send (0/$totalCount)';
    } else {
      return 'Partially sent: $successCount succeeded, $failureCount failed ($successCount/$totalCount)';
    }
  }

  /// Get failed recipients for retry
  List<String> get failedRecipients {
    return results.entries
        .where((entry) => !entry.value.success)
        .map((entry) => entry.key)
        .toList();
  }

  /// Get successful recipients
  List<String> get successfulRecipients {
    return results.entries
        .where((entry) => entry.value.success)
        .map((entry) => entry.key)
        .toList();
  }
}

/// Result for individual SMS recipient
class SmsRecipientResult {
  final String phoneNumber;
  final bool success;
  final String? error;
  final DateTime timestamp;
  final Duration? duration;

  SmsRecipientResult({
    required this.phoneNumber,
    required this.success,
    this.error,
    required this.timestamp,
    this.duration,
  });

  String get statusMessage {
    if (success) {
      return 'Sent successfully';
    } else {
      return error ?? 'Failed to send';
    }
  }
}