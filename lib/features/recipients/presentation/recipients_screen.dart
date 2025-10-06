import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../data/contacts_repository.dart';
import '../../controllers/app_controller.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/text_input.dart';
import '../../../widgets/contact_chip.dart';

/// Screen for managing recipients (manual input and contact selection)
class RecipientsScreen extends ConsumerStatefulWidget {
  const RecipientsScreen({super.key});

  @override
  ConsumerState<RecipientsScreen> createState() => _RecipientsScreenState();
}

class _RecipientsScreenState extends ConsumerState<RecipientsScreen> {
  final _contactsRepository = ContactsRepository();
  final _manualInputController = TextEditingController();
  
  List<Contact> _allContacts = [];
  List<Contact> _filteredContacts = [];
  Map<String, String> _contactNames = {};
  bool _isLoadingContacts = false;
  bool _hasContactsPermission = false;
  String? _contactsError;
  bool _showContactPicker = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _checkContactsPermission();
  }

  @override
  void dispose() {
    _manualInputController.dispose();
    super.dispose();
  }

  Future<void> _checkContactsPermission() async {
    final hasPermission = await _contactsRepository.hasContactsPermission();
    setState(() {
      _hasContactsPermission = hasPermission;
    });
    
    if (hasPermission) {
      _loadContacts();
    }
  }

  Future<void> _requestContactsPermission() async {
    final granted = await _contactsRepository.requestContactsPermission();
    
    if (granted) {
      setState(() {
        _hasContactsPermission = true;
        _contactsError = null;
      });
      _loadContacts();
    } else {
      final isPermanentlyDenied = 
          await _contactsRepository.isContactsPermissionPermanentlyDenied();
      
      setState(() {
        _contactsError = isPermanentlyDenied
            ? 'Contacts permission permanently denied. Please enable it in settings.'
            : 'Contacts permission is required to select from your contacts.';
      });
    }
  }

  Future<void> _loadContacts() async {
    setState(() {
      _isLoadingContacts = true;
      _contactsError = null;
    });

    try {
      final contacts = await _contactsRepository.getAllContacts();
      final phoneMap = _contactsRepository.contactsToPhoneMap(contacts);
      
      setState(() {
        _allContacts = contacts;
        _filteredContacts = contacts;
        _contactNames = phoneMap;
        _isLoadingContacts = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingContacts = false;
        _contactsError = e.toString();
      });
    }
  }

  void _filterContacts(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredContacts = _allContacts;
      } else {
        _filteredContacts = _allContacts.where((contact) {
          final displayName = _contactsRepository.getDisplayName(contact).toLowerCase();
          final phoneNumbers = _contactsRepository.extractPhoneNumbers(contact);
          
          return displayName.contains(query.toLowerCase()) ||
              phoneNumbers.any((phone) => phone.contains(query));
        }).toList();
      }
    });
  }

  void _addManualRecipients() {
    final input = _manualInputController.text.trim();
    if (input.isEmpty) return;

    ref.read(appControllerProvider.notifier).addRecipientsFromText(input);
    _manualInputController.clear();
  }

  void _addContactRecipient(Contact contact) {
    final phoneNumbers = _contactsRepository.extractPhoneNumbers(contact);
    
    if (phoneNumbers.isEmpty) {
      _showErrorSnackBar('This contact has no valid phone numbers');
      return;
    }

    // If contact has multiple numbers, add the first one
    // In a real app, you might want to show a dialog to let user choose
    final controller = ref.read(appControllerProvider.notifier);
    controller.addRecipient(phoneNumbers.first);
  }

  void _removeRecipient(String phoneNumber) {
    ref.read(appControllerProvider.notifier).removeRecipient(phoneNumber);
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

  void _proceedToPreview() {
    final appState = ref.read(appControllerProvider);
    
    if (appState.recipients.isEmpty) {
      _showErrorSnackBar('Please add at least one recipient');
      return;
    }

    context.push('/preview');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = ref.watch(appControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Recipients'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Message preview card
                  _buildMessagePreview(appState.messageText, theme),
                  const SizedBox(height: 24),
                  
                  // Manual input section
                  _buildManualInputSection(theme),
                  const SizedBox(height: 24),
                  
                  // Contact picker section
                  _buildContactPickerSection(theme),
                  const SizedBox(height: 24),
                  
                  // Selected recipients
                  _buildSelectedRecipients(appState, theme),
                ],
              ),
            ),
          ),
          
          // Bottom action bar
          _buildBottomActionBar(appState, theme),
        ],
      ),
    );
  }

  Widget _buildMessagePreview(String message, ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.message,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Message to Send',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: theme.colorScheme.outline.withOpacity(0.3),
                ),
              ),
              child: Text(
                message.isEmpty ? 'No message content' : message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: message.isEmpty 
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.onSurface,
                  fontStyle: message.isEmpty ? FontStyle.italic : null,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildManualInputSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Add Phone Numbers',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Enter phone numbers separated by commas',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        
        Row(
          children: [
            Expanded(
              child: TextInput(
                label: 'Phone Numbers',
                hint: '+1234567890, +9876543210',
                value: _manualInputController.text,
                onChanged: (value) => _manualInputController.text = value,
                prefixIcon: Icons.phone,
                keyboardType: TextInputType.phone,
                maxLines: 2,
              ),
            ),
            const SizedBox(width: 12),
            CustomButton(
              text: 'Add',
              onPressed: _addManualRecipients,
              variant: ButtonVariant.primary,
              icon: Icons.add,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContactPickerSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Select from Contacts',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (_hasContactsPermission)
              IconButton(
                icon: Icon(_showContactPicker ? Icons.expand_less : Icons.expand_more),
                onPressed: () {
                  setState(() {
                    _showContactPicker = !_showContactPicker;
                  });
                },
                tooltip: _showContactPicker ? 'Hide contacts' : 'Show contacts',
              ),
          ],
        ),
        const SizedBox(height: 8),
        
        if (!_hasContactsPermission) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(
                    Icons.contacts,
                    size: 48,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Access Your Contacts',
                    style: theme.textTheme.titleSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _contactsError ?? 'Grant contacts permission to select recipients from your phone.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    text: 'Grant Permission',
                    onPressed: _requestContactsPermission,
                    icon: Icons.contacts,
                    fullWidth: true,
                  ),
                ],
              ),
            ),
          ),
        ] else if (_showContactPicker) ...[
          if (_isLoadingContacts) ...[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),
            ),
          ] else if (_contactsError != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: theme.colorScheme.error,
                      size: 32,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Error Loading Contacts',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _contactsError!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    CustomButton(
                      text: 'Retry',
                      onPressed: _loadContacts,
                      icon: Icons.refresh,
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            // Search bar
            TextInput(
              label: 'Search Contacts',
              hint: 'Search by name or phone number',
              value: _searchQuery,
              onChanged: _filterContacts,
              prefixIcon: Icons.search,
            ),
            const SizedBox(height: 12),
            
            // Contacts list
            Card(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView.builder(
                  itemCount: _filteredContacts.length,
                  itemBuilder: (context, index) {
                    final contact = _filteredContacts[index];
                    final displayName = _contactsRepository.getDisplayName(contact);
                    final phoneNumbers = _contactsRepository.extractPhoneNumbers(contact);
                    
                    if (phoneNumbers.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primary,
                        child: Text(
                          displayName.substring(0, 1).toUpperCase(),
                          style: TextStyle(
                            color: theme.colorScheme.onPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      title: Text(displayName),
                      subtitle: Text(phoneNumbers.first),
                      trailing: const Icon(Icons.add),
                      onTap: () => _addContactRecipient(contact),
                    );
                  },
                ),
              ),
            ),
          ],
        ] else ...[
          CustomButton(
            text: 'Select from Contacts',
            onPressed: () {
              setState(() {
                _showContactPicker = true;
              });
            },
            variant: ButtonVariant.outlined,
            icon: Icons.contacts,
            fullWidth: true,
          ),
        ],
      ],
    );
  }

  Widget _buildSelectedRecipients(AppState appState, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Selected Recipients (${appState.recipients.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (appState.recipients.isNotEmpty)
              TextButton(
                onPressed: () {
                  ref.read(appControllerProvider.notifier).clearRecipients();
                },
                child: const Text('Clear All'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        
        ContactChipList(
          phoneNumbers: appState.recipients,
          contactNames: _contactNames,
          onDeleted: _removeRecipient,
        ),
        
        if (appState.errorMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.error_outline,
                  color: theme.colorScheme.error,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appState.errorMessage!,
                    style: TextStyle(
                      color: theme.colorScheme.onErrorContainer,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBottomActionBar(AppState appState, ThemeData theme) {
    return Container(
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
        child: Row(
          children: [
            Expanded(
              child: CustomButton(
                text: 'Back to Scan',
                onPressed: () => Navigator.of(context).pop(),
                variant: ButtonVariant.outlined,
                icon: Icons.qr_code_scanner,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: CustomButton(
                text: 'Preview Message',
                onPressed: appState.recipients.isNotEmpty ? _proceedToPreview : null,
                icon: Icons.preview,
                fullWidth: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}