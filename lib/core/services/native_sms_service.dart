import 'package:flutter/services.dart';
import 'dart:developer' as developer;

/// Information about a SIM card
class SimInfo {
  final int slot;
  final int subscriptionId;
  final String displayName;
  final String carrierName;
  final String phoneNumber;
  final int simSlotIndex;

  SimInfo({
    required this.slot,
    required this.subscriptionId,
    required this.displayName,
    required this.carrierName,
    required this.phoneNumber,
    required this.simSlotIndex,
  });

  factory SimInfo.fromMap(Map<String, dynamic> map) {
    return SimInfo(
      slot: map['slot'] as int,
      subscriptionId: map['subscriptionId'] as int,
      displayName: map['displayName'] as String,
      carrierName: map['carrierName'] as String,
      phoneNumber: map['phoneNumber'] as String,
      simSlotIndex: map['simSlotIndex'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'slot': slot,
      'subscriptionId': subscriptionId,
      'displayName': displayName,
      'carrierName': carrierName,
      'phoneNumber': phoneNumber,
      'simSlotIndex': simSlotIndex,
    };
  }

  @override
  String toString() {
    return '$displayName ($carrierName)';
  }

  /// Get a user-friendly description of the SIM
  String get description {
    if (phoneNumber != 'Unknown' && phoneNumber != 'Permission Required') {
      return '$displayName - $carrierName ($phoneNumber)';
    } else {
      return '$displayName - $carrierName';
    }
  }
}

/// Native SMS service using platform channels for direct SMS sending
class NativeSmsService {
  static const MethodChannel _channel = MethodChannel('qr_sms/sms');

  /// Send SMS directly using native Android SMS manager
  static Future<SmsResult> sendSMS({
    required String phoneNumber,
    required String message,
    int? simSlot,
  }) async {
    developer.log('🔄 Attempting to send SMS...', name: 'NativeSmsService');
    developer.log('📱 Phone: $phoneNumber, SIM Slot: $simSlot, Message Length: ${message.length}', name: 'NativeSmsService');
    
    try {
      final result = await _channel.invokeMethod('sendSMS', {
        'phoneNumber': phoneNumber,
        'message': message,
        'simSlot': simSlot ?? -1,
      });
      
      developer.log('✅ SMS sent successfully: $result', name: 'NativeSmsService');
      return SmsResult.success(message: result as String);
    } on PlatformException catch (e) {
      developer.log('❌ Platform error sending SMS: ${e.code} - ${e.message}', name: 'NativeSmsService');
      return SmsResult.error(
        code: e.code,
        message: e.message ?? 'Unknown error occurred',
      );
    } catch (e) {
      developer.log('❌ Unknown error sending SMS: $e', name: 'NativeSmsService');
      return SmsResult.error(
        code: 'UNKNOWN_ERROR',
        message: e.toString(),
      );
    }
  }

  /// Get available SIM cards on the device
  static Future<List<SimInfo>> getAvailableSims() async {
    developer.log('🔍 Getting available SIMs...', name: 'NativeSmsService');
    
    try {
      final result = await _channel.invokeMethod('getAvailableSims');
      final List<dynamic> simList = result as List<dynamic>;
      
      final sims = simList.map((simData) {
        final Map<String, dynamic> sim = Map<String, dynamic>.from(simData);
        return SimInfo.fromMap(sim);
      }).toList();
      
      developer.log('📱 Found ${sims.length} SIM(s):', name: 'NativeSmsService');
      for (var sim in sims) {
        developer.log('  - ${sim.description}', name: 'NativeSmsService');
      }
      
      return sims;
    } catch (e) {
      developer.log('❌ Error getting SIMs: $e, returning default', name: 'NativeSmsService');
      // Return default SIM if error occurs
      return [
        SimInfo(
          slot: 0,
          subscriptionId: -1,
          displayName: 'Default SIM',
          carrierName: 'Default',
          phoneNumber: 'Unknown',
          simSlotIndex: 0,
        ),
      ];
    }
  }

  /// Check if SMS permission is granted
  static Future<bool> checkSMSPermission() async {
    developer.log('🔐 Checking SMS permission...', name: 'NativeSmsService');
    try {
      final result = await _channel.invokeMethod('checkSMSPermission');
      developer.log('🔐 SMS Permission: ${result ? "✅ Granted" : "❌ Denied"}', name: 'NativeSmsService');
      return result as bool;
    } catch (e) {
      developer.log('❌ Error checking SMS permission: $e', name: 'NativeSmsService');
      return false;
    }
  }

  /// Request SMS permission
  static Future<bool> requestSMSPermission() async {
    developer.log('🔐 Requesting SMS permission...', name: 'NativeSmsService');
    try {
      final result = await _channel.invokeMethod('requestSMSPermission');
      developer.log('🔐 SMS Permission Request Result: ${result ? "✅ Granted" : "❌ Denied"}', name: 'NativeSmsService');
      return result as bool;
    } catch (e) {
      developer.log('❌ Error requesting SMS permission: $e', name: 'NativeSmsService');
      return false;
    }
  }

  /// Check if phone state permission is granted (needed for dual-SIM details)
  static Future<bool> checkPhoneStatePermission() async {
    developer.log('🔐 Checking phone state permission...', name: 'NativeSmsService');
    try {
      final result = await _channel.invokeMethod('checkPhoneStatePermission');
      developer.log('🔐 Phone State Permission: ${result ? "✅ Granted" : "❌ Denied"}', name: 'NativeSmsService');
      return result as bool;
    } catch (e) {
      developer.log('❌ Error checking phone state permission: $e', name: 'NativeSmsService');
      return false;
    }
  }

  /// Request phone state permission (needed for dual-SIM details)
  static Future<bool> requestPhoneStatePermission() async {
    developer.log('🔐 Requesting phone state permission...', name: 'NativeSmsService');
    try {
      final result = await _channel.invokeMethod('requestPhoneStatePermission');
      developer.log('🔐 Phone State Permission Request Result: ${result ? "✅ Granted" : "❌ Denied"}', name: 'NativeSmsService');
      return result as bool;
    } catch (e) {
      developer.log('❌ Error requesting phone state permission: $e', name: 'NativeSmsService');
      return false;
    }
  }
}

/// Result of SMS sending operation
class SmsResult {
  final bool isSuccess;
  final String? errorCode;
  final String message;

  SmsResult._({
    required this.isSuccess,
    this.errorCode,
    required this.message,
  });

  factory SmsResult.success({required String message}) {
    return SmsResult._(
      isSuccess: true,
      message: message,
    );
  }

  factory SmsResult.error({
    required String code,
    required String message,
  }) {
    return SmsResult._(
      isSuccess: false,
      errorCode: code,
      message: message,
    );
  }
}