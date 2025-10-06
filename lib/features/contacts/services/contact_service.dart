import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/contact.dart';

class ContactService {
  static const String _contactsKey = 'contacts_list';
  
  ContactService._();
  static final ContactService _instance = ContactService._();
  static ContactService get instance => _instance;

  SharedPreferences? _prefs;

  Future<void> initialize() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Future<SharedPreferences> get _preferences async {
    if (_prefs == null) {
      await initialize();
    }
    return _prefs!;
  }

  /// Get all contacts from local storage
  Future<List<Contact>> getContacts() async {
    try {
      final prefs = await _preferences;
      final contactsJson = prefs.getStringList(_contactsKey) ?? [];
      
      return contactsJson
          .map((json) => Contact.fromJson(jsonDecode(json)))
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } catch (e) {
      print('Error loading contacts: $e');
      return [];
    }
  }

  /// Save a new contact
  Future<bool> addContact(Contact contact) async {
    try {
      final contacts = await getContacts();
      
      // Check for duplicate phone numbers
      if (contacts.any((c) => c.phoneNumber == contact.phoneNumber)) {
        return false; // Duplicate phone number
      }
      
      contacts.add(contact);
      return await _saveContacts(contacts);
    } catch (e) {
      print('Error adding contact: $e');
      return false;
    }
  }

  /// Update an existing contact
  Future<bool> updateContact(Contact updatedContact) async {
    try {
      final contacts = await getContacts();
      final index = contacts.indexWhere((c) => c.id == updatedContact.id);
      
      if (index == -1) {
        return false; // Contact not found
      }

      // Check for duplicate phone numbers (excluding current contact)
      if (contacts.any((c) => 
          c.id != updatedContact.id && c.phoneNumber == updatedContact.phoneNumber)) {
        return false; // Duplicate phone number
      }
      
      contacts[index] = updatedContact;
      return await _saveContacts(contacts);
    } catch (e) {
      print('Error updating contact: $e');
      return false;
    }
  }

  /// Delete a contact
  Future<bool> deleteContact(String contactId) async {
    try {
      final contacts = await getContacts();
      final initialLength = contacts.length;
      
      contacts.removeWhere((c) => c.id == contactId);
      
      if (contacts.length == initialLength) {
        return false; // Contact not found
      }
      
      return await _saveContacts(contacts);
    } catch (e) {
      print('Error deleting contact: $e');
      return false;
    }
  }

  /// Get a specific contact by ID
  Future<Contact?> getContact(String contactId) async {
    try {
      final contacts = await getContacts();
      return contacts.firstWhere(
        (c) => c.id == contactId,
        orElse: () => throw StateError('Contact not found'),
      );
    } catch (e) {
      return null;
    }
  }

  /// Get contact count
  Future<int> getContactCount() async {
    final contacts = await getContacts();
    return contacts.length;
  }

  /// Check if phone number already exists
  Future<bool> phoneNumberExists(String phoneNumber, {String? excludeContactId}) async {
    final contacts = await getContacts();
    return contacts.any((c) => 
        c.phoneNumber == phoneNumber && 
        (excludeContactId == null || c.id != excludeContactId));
  }

  /// Clear all contacts (for testing/reset purposes)
  Future<bool> clearAllContacts() async {
    try {
      final prefs = await _preferences;
      return await prefs.remove(_contactsKey);
    } catch (e) {
      print('Error clearing contacts: $e');
      return false;
    }
  }

  /// Export contacts as JSON string
  Future<String> exportContacts() async {
    final contacts = await getContacts();
    final contactsJson = contacts.map((c) => c.toJson()).toList();
    return jsonEncode(contactsJson);
  }

  /// Import contacts from JSON string
  Future<bool> importContacts(String jsonString, {bool replaceExisting = false}) async {
    try {
      final List<dynamic> contactsJson = jsonDecode(jsonString);
      final importedContacts = contactsJson
          .map((json) => Contact.fromJson(json))
          .toList();

      List<Contact> existingContacts = [];
      if (!replaceExisting) {
        existingContacts = await getContacts();
      }

      // Merge contacts, avoiding duplicates by phone number
      final allContacts = <Contact>[];
      final phoneNumbers = <String>{};

      // Add existing contacts first
      for (final contact in existingContacts) {
        if (!phoneNumbers.contains(contact.phoneNumber)) {
          allContacts.add(contact);
          phoneNumbers.add(contact.phoneNumber);
        }
      }

      // Add imported contacts if phone number doesn't exist
      for (final contact in importedContacts) {
        if (!phoneNumbers.contains(contact.phoneNumber)) {
          allContacts.add(contact);
          phoneNumbers.add(contact.phoneNumber);
        }
      }

      return await _saveContacts(allContacts);
    } catch (e) {
      print('Error importing contacts: $e');
      return false;
    }
  }

  /// Private method to save contacts list
  Future<bool> _saveContacts(List<Contact> contacts) async {
    try {
      final prefs = await _preferences;
      final contactsJson = contacts
          .map((contact) => jsonEncode(contact.toJson()))
          .toList();
      
      return await prefs.setStringList(_contactsKey, contactsJson);
    } catch (e) {
      print('Error saving contacts: $e');
      return false;
    }
  }
}