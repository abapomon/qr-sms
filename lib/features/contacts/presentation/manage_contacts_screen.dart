import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/contact.dart';
import '../providers/contact_provider.dart';
import '../widgets/contact_form_dialog.dart';

class ManageContactsScreen extends ConsumerStatefulWidget {
  const ManageContactsScreen({super.key});

  @override
  ConsumerState<ManageContactsScreen> createState() => _ManageContactsScreenState();
}

class _ManageContactsScreenState extends ConsumerState<ManageContactsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSelectionMode = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final contactsAsync = ref.watch(contactListProvider);
    final selectedContacts = ref.watch(selectedContactsProvider);
    final filteredContacts = ref.watch(filteredContactsProvider(_searchQuery));

    return Scaffold(
      appBar: AppBar(
        title: _isSelectionMode
            ? Text('${selectedContacts.length} selected')
            : const Text('Manage Contacts'),
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _exitSelectionMode,
              )
            : null,
        actions: _buildAppBarActions(),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search contacts...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),
          ),
          
          // Contact list
          Expanded(
            child: contactsAsync.when(
              data: (contacts) => _buildContactList(filteredContacts),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => _buildErrorWidget(error.toString()),
            ),
          ),
        ],
      ),
      floatingActionButton: _isSelectionMode
          ? null
          : FloatingActionButton(
              onPressed: _addContact,
              tooltip: 'Add Contact',
              child: const Icon(Icons.add),
            ),
    );
  }

  List<Widget> _buildAppBarActions() {
    if (_isSelectionMode) {
      return [
        IconButton(
          icon: const Icon(Icons.delete),
          onPressed: ref.watch(selectedContactsProvider).isEmpty
              ? null
              : _deleteSelectedContacts,
          tooltip: 'Delete selected',
        ),
      ];
    }

    return [
      PopupMenuButton<String>(
        onSelected: _handleMenuAction,
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: 'select_all',
            child: Row(
              children: [
                Icon(Icons.select_all),
                SizedBox(width: 8),
                Text('Select Multiple'),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'clear_all',
            child: Row(
              children: [
                Icon(Icons.clear_all),
                SizedBox(width: 8),
                Text('Clear All'),
              ],
            ),
          ),
        ],
      ),
    ];
  }

  Widget _buildContactList(List<Contact> contacts) {
    if (contacts.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return _buildContactTile(contact);
      },
    );
  }

  Widget _buildContactTile(Contact contact) {
    final theme = Theme.of(context);
    final selectedContacts = ref.watch(selectedContactsProvider);
    final isSelected = selectedContacts.contains(contact.id);

    return Dismissible(
      key: Key(contact.id),
      background: Container(
        color: theme.colorScheme.error,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 16),
        child: Icon(
          Icons.delete,
          color: theme.colorScheme.onError,
        ),
      ),
      secondaryBackground: Container(
        color: theme.colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: Icon(
          Icons.delete,
          color: theme.colorScheme.onError,
        ),
      ),
      confirmDismiss: (direction) => _confirmDelete(contact),
      child: ListTile(
        leading: _isSelectionMode
            ? Checkbox(
                value: isSelected,
                onChanged: (value) => _toggleContactSelection(contact.id),
              )
            : CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  contact.name.isNotEmpty
                      ? contact.name[0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
        title: Text(
          contact.name,
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Text(
          contact.phoneNumber,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: _isSelectionMode
            ? null
            : PopupMenuButton<String>(
                onSelected: (action) => _handleContactAction(action, contact),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete),
                        SizedBox(width: 8),
                        Text('Delete'),
                      ],
                    ),
                  ),
                ],
              ),
        onTap: _isSelectionMode
            ? () => _toggleContactSelection(contact.id)
            : () => _editContact(contact),
        onLongPress: () => _startSelectionMode(contact.id),
        selected: isSelected,
      ),
    );
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.contacts,
                size: 80,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                _searchQuery.isNotEmpty ? 'No contacts found' : 'No contacts yet',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _searchQuery.isNotEmpty
                    ? 'Try adjusting your search'
                    : 'Add your first contact to get started',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (_searchQuery.isEmpty) ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _addContact,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Contact'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorWidget(String error) {
    final theme = Theme.of(context);
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 80,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading contacts',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => ref.read(contactListProvider.notifier).loadContacts(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  void _addContact() {
    showContactFormDialog(context: context);
  }

  void _editContact(Contact contact) {
    showContactFormDialog(
      context: context,
      contact: contact,
    );
  }

  Future<bool> _confirmDelete(Contact contact) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Contact'),
        content: Text('Are you sure you want to delete ${contact.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (result == true) {
      await _deleteContact(contact.id);
    }

    return false; // Always return false to prevent default dismissal
  }

  Future<void> _deleteContact(String contactId) async {
    final success = await ref.read(contactListProvider.notifier).deleteContact(contactId);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Contact deleted' : 'Failed to delete contact'),
          backgroundColor: success
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _handleContactAction(String action, Contact contact) {
    switch (action) {
      case 'edit':
        _editContact(contact);
        break;
      case 'delete':
        _confirmDelete(contact);
        break;
    }
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'select_all':
        _startSelectionMode();
        break;
      case 'clear_all':
        _confirmClearAll();
        break;
    }
  }

  void _startSelectionMode([String? initialContactId]) {
    setState(() => _isSelectionMode = true);
    ref.read(selectedContactsProvider.notifier).state = 
        initialContactId != null ? {initialContactId} : {};
  }

  void _exitSelectionMode() {
    setState(() => _isSelectionMode = false);
    ref.read(selectedContactsProvider.notifier).state = {};
  }

  void _toggleContactSelection(String contactId) {
    final selectedContacts = ref.read(selectedContactsProvider);
    final newSelection = Set<String>.from(selectedContacts);
    
    if (newSelection.contains(contactId)) {
      newSelection.remove(contactId);
    } else {
      newSelection.add(contactId);
    }
    
    ref.read(selectedContactsProvider.notifier).state = newSelection;
  }

  Future<void> _deleteSelectedContacts() async {
    final selectedContacts = ref.read(selectedContactsProvider);
    if (selectedContacts.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Contacts'),
        content: Text('Are you sure you want to delete ${selectedContacts.length} contact(s)?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final deletedCount = await ref.read(contactListProvider.notifier)
          .deleteContacts(selectedContacts.toList());
      
      _exitSelectionMode();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$deletedCount contact(s) deleted'),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
    }
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Contacts'),
        content: const Text('Are you sure you want to delete all contacts? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await ref.read(contactListProvider.notifier).clearAllContacts();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? 'All contacts cleared' : 'Failed to clear contacts'),
            backgroundColor: success
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }
}