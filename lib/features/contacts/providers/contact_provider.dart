import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/contact.dart';
import '../services/contact_service.dart';

// Contact service provider
final contactServiceProvider = Provider<ContactService>((ref) {
  return ContactService.instance;
});

// Contact list state provider
final contactListProvider = StateNotifierProvider<ContactListNotifier, AsyncValue<List<Contact>>>((ref) {
  final contactService = ref.watch(contactServiceProvider);
  return ContactListNotifier(contactService);
});

// Contact count provider
final contactCountProvider = Provider<AsyncValue<int>>((ref) {
  return ref.watch(contactListProvider).when(
    data: (contacts) => AsyncValue.data(contacts.length),
    loading: () => const AsyncValue.loading(),
    error: (error, stack) => AsyncValue.error(error, stack),
  );
});

// Selected contacts for operations (multi-select)
final selectedContactsProvider = StateProvider<Set<String>>((ref) => {});

class ContactListNotifier extends StateNotifier<AsyncValue<List<Contact>>> {
  final ContactService _contactService;

  ContactListNotifier(this._contactService) : super(const AsyncValue.loading()) {
    loadContacts();
  }

  /// Load all contacts
  Future<void> loadContacts() async {
    try {
      state = const AsyncValue.loading();
      await _contactService.initialize();
      final contacts = await _contactService.getContacts();
      state = AsyncValue.data(contacts);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Add a new contact
  Future<bool> addContact({
    required String name,
    required String phoneNumber,
  }) async {
    try {
      // Validate input
      if (name.trim().isEmpty || phoneNumber.trim().isEmpty) {
        return false;
      }

      // Clean phone number
      final cleanPhoneNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
      
      // Check for duplicate
      if (await _contactService.phoneNumberExists(cleanPhoneNumber)) {
        return false;
      }

      final contact = Contact.create(
        name: name.trim(),
        phoneNumber: cleanPhoneNumber,
      );

      final success = await _contactService.addContact(contact);
      if (success) {
        await loadContacts(); // Refresh the list
      }
      return success;
    } catch (error) {
      print('Error adding contact: $error');
      return false;
    }
  }

  /// Update an existing contact
  Future<bool> updateContact(Contact contact) async {
    try {
      final success = await _contactService.updateContact(contact);
      if (success) {
        await loadContacts(); // Refresh the list
      }
      return success;
    } catch (error) {
      print('Error updating contact: $error');
      return false;
    }
  }

  /// Delete a contact
  Future<bool> deleteContact(String contactId) async {
    try {
      final success = await _contactService.deleteContact(contactId);
      if (success) {
        await loadContacts(); // Refresh the list
      }
      return success;
    } catch (error) {
      print('Error deleting contact: $error');
      return false;
    }
  }

  /// Delete multiple contacts
  Future<int> deleteContacts(List<String> contactIds) async {
    int deletedCount = 0;
    for (final contactId in contactIds) {
      try {
        final success = await _contactService.deleteContact(contactId);
        if (success) deletedCount++;
      } catch (error) {
        print('Error deleting contact $contactId: $error');
      }
    }
    
    if (deletedCount > 0) {
      await loadContacts(); // Refresh the list
    }
    return deletedCount;
  }

  /// Get a specific contact
  Future<Contact?> getContact(String contactId) async {
    return await _contactService.getContact(contactId);
  }

  /// Check if phone number exists
  Future<bool> phoneNumberExists(String phoneNumber, {String? excludeContactId}) async {
    return await _contactService.phoneNumberExists(phoneNumber, excludeContactId: excludeContactId);
  }

  /// Clear all contacts
  Future<bool> clearAllContacts() async {
    try {
      final success = await _contactService.clearAllContacts();
      if (success) {
        await loadContacts(); // Refresh the list
      }
      return success;
    } catch (error) {
      print('Error clearing contacts: $error');
      return false;
    }
  }

  /// Export contacts
  Future<String> exportContacts() async {
    return await _contactService.exportContacts();
  }

  /// Import contacts
  Future<bool> importContacts(String jsonString, {bool replaceExisting = false}) async {
    try {
      final success = await _contactService.importContacts(jsonString, replaceExisting: replaceExisting);
      if (success) {
        await loadContacts(); // Refresh the list
      }
      return success;
    } catch (error) {
      print('Error importing contacts: $error');
      return false;
    }
  }
}

// Utility providers for UI
final filteredContactsProvider = Provider.family<List<Contact>, String>((ref, searchQuery) {
  final contactsAsync = ref.watch(contactListProvider);
  
  return contactsAsync.when(
    data: (contacts) {
      if (searchQuery.isEmpty) return contacts;
      
      final query = searchQuery.toLowerCase();
      return contacts.where((contact) =>
          contact.name.toLowerCase().contains(query) ||
          contact.phoneNumber.contains(query)
      ).toList();
    },
    loading: () => [],
    error: (_, __) => [],
  );
});

// Provider for checking if contact list is empty
final isContactListEmptyProvider = Provider<bool>((ref) {
  final contactsAsync = ref.watch(contactListProvider);
  return contactsAsync.when(
    data: (contacts) => contacts.isEmpty,
    loading: () => false,
    error: (_, __) => true,
  );
});