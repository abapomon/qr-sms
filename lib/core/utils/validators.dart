/// Validation utilities for the Trybe Co-Living app
class Validators {
  /// Validates phone number format.
  /// Accepts international format with optional + prefix.
  /// Length should be between 10-15 digits.
  static bool isValidPhoneNumber(String phoneNumber) {
    if (phoneNumber.trim().isEmpty) return false;
    
    // Remove all non-digit characters except +
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    
    // Check if it matches the phone number pattern
    final phoneRegex = RegExp(r'^\+?[0-9]{10,15}$');
    return phoneRegex.hasMatch(cleanNumber);
  }

  /// Validates QR code content.
  /// Content must be non-empty and not exceed 500 characters.
  static String? validateQRContent(String content) {
    if (content.trim().isEmpty) {
      return 'QR content cannot be empty';
    }
    
    if (content.length > 500) {
      return 'QR content too long (max 500 characters)';
    }
    
    return null; // Valid content
  }

  /// Formats phone number for display.
  /// Removes extra characters but keeps + prefix if present.
  static String formatPhoneNumber(String phoneNumber) {
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    return cleanNumber;
  }

  /// Validates message text before sending.
  /// Message should not be empty and should have reasonable length.
  static String? validateMessage(String message) {
    if (message.trim().isEmpty) {
      return 'Message cannot be empty';
    }
    
    if (message.length > 1000) {
      return 'Message too long (max 1000 characters)';
    }
    
    return null; // Valid message
  }

  /// Validates recipient list.
  /// At least one valid recipient must be present.
  static String? validateRecipients(List<String> recipients) {
    if (recipients.isEmpty) {
      return 'At least one recipient is required';
    }
    
    final validRecipients = recipients.where(isValidPhoneNumber).toList();
    if (validRecipients.isEmpty) {
      return 'At least one valid phone number is required';
    }
    
    if (recipients.length > 50) {
      return 'Too many recipients (max 50)';
    }
    
    return null; // Valid recipients list
  }

  /// Parses comma-separated phone numbers from text input.
  /// Returns a list of cleaned phone numbers.
  static List<String> parsePhoneNumbers(String input) {
    if (input.trim().isEmpty) return [];
    
    return input
        .split(',')
        .map((number) => formatPhoneNumber(number.trim()))
        .where((number) => number.isNotEmpty && isValidPhoneNumber(number))
        .toList();
  }

  /// Removes duplicate phone numbers from a list.
  /// Maintains original order of first occurrence.
  static List<String> removeDuplicateNumbers(List<String> phoneNumbers) {
    final seen = <String>{};
    return phoneNumbers.where((number) => seen.add(number)).toList();
  }
}