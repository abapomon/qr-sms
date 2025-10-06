import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/utils/validators.dart';

/// Repository for handling contact-related operations
class ContactsRepository {
  /// Retrieves all contacts from the device
  Future<List<Contact>> getAllContacts() async {
    try {
      final hasPermission = await Permission.contacts.isGranted;
      if (!hasPermission) {
        final status = await Permission.contacts.request();
        if (!status.isGranted) {
          throw ContactsException('Contacts permission denied');
        }
      }

      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withThumbnail: false,
        withPhoto: false,
      );
      
      return contacts;
    } catch (e) {
      throw ContactsException('Failed to retrieve contacts: ${e.toString()}');
    }
  }

  /// Searches contacts by name or phone number
  Future<List<Contact>> searchContacts(String query) async {
    try {
      final hasPermission = await Permission.contacts.isGranted;
      if (!hasPermission) {
        throw ContactsException('Contacts permission required');
      }

      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withThumbnail: false,
        withPhoto: false,
      );
      
      // Filter contacts by query
      return contacts.where((contact) {
        final displayName = getDisplayName(contact).toLowerCase();
        final phoneNumbers = extractPhoneNumbers(contact);
        
        return displayName.contains(query.toLowerCase()) ||
            phoneNumbers.any((phone) => phone.contains(query));
      }).toList();
    } catch (e) {
      throw ContactsException('Failed to search contacts: ${e.toString()}');
    }
  }

  /// Extracts phone numbers from a contact
  List<String> extractPhoneNumbers(Contact contact) {
    if (contact.phones.isEmpty) {
      return [];
    }

    return contact.phones
        .where((phone) => phone.number.isNotEmpty)
        .map((phone) => Validators.formatPhoneNumber(phone.number))
        .where((number) => Validators.isValidPhoneNumber(number))
        .toList();
  }

  /// Gets display name for a contact
  String getDisplayName(Contact contact) {
    if (contact.displayName.isNotEmpty) {
      return contact.displayName;
    }
    
    if (contact.name.first.isNotEmpty && contact.name.last.isNotEmpty) {
      return '${contact.name.first} ${contact.name.last}';
    }
    
    if (contact.name.first.isNotEmpty) {
      return contact.name.first;
    }
    
    if (contact.name.last.isNotEmpty) {
      return contact.name.last;
    }
    
    return 'Unknown Contact';
  }

  /// Converts contacts to a map of phone numbers to names
  Map<String, String> contactsToPhoneMap(List<Contact> contacts) {
    final phoneMap = <String, String>{};
    
    for (final contact in contacts) {
      final phoneNumbers = extractPhoneNumbers(contact);
      final displayName = getDisplayName(contact);
      
      for (final phoneNumber in phoneNumbers) {
        phoneMap[phoneNumber] = displayName;
      }
    }
    
    return phoneMap;
  }

  /// Checks if contacts permission is available
  Future<bool> hasContactsPermission() async {
    return await Permission.contacts.isGranted;
  }

  /// Requests contacts permission
  Future<bool> requestContactsPermission() async {
    final status = await Permission.contacts.request();
    return status.isGranted;
  }

  /// Checks if contacts permission is permanently denied
  Future<bool> isContactsPermissionPermanentlyDenied() async {
    final status = await Permission.contacts.status;
    return status.isPermanentlyDenied;
  }
}

/// Exception thrown when contact operations fail
class ContactsException implements Exception {
  final String message;
  
  ContactsException(this.message);
  
  @override
  String toString() => 'ContactsException: $message';
}