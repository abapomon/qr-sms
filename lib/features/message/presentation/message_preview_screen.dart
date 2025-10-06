import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/app_controller.dart';
import '../../contacts/providers/contact_provider.dart';

import '../../../widgets/contact_chip.dart';



/// Screen for previewing and sending messages
class MessagePreviewScreen extends ConsumerStatefulWidget {
  const MessagePreviewScreen({super.key});

  @override
  ConsumerState<MessagePreviewScreen> createState() => _MessagePreviewScreenState();
}

class _MessagePreviewScreenState extends ConsumerState<MessagePreviewScreen> {

  late TextEditingController _messageController;
  



  @override
  void initState() {
    super.initState();
    final appState = ref.read(appControllerProvider);
    _messageController = TextEditingController(text: appState.messageText);

    
    // Automatically load contacts if no recipients are set
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (appState.recipients.isEmpty) {
        _loadContactsAsRecipients();
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }



  Future<void> _loadContactsAsRecipients() async {
    try {
      // Load contacts
      final contactNotifier = ref.read(contactListProvider.notifier);
      await contactNotifier.loadContacts();
      
      final contactsAsync = ref.read(contactListProvider);
      final contacts = contactsAsync.asData?.value ?? [];
      
      if (contacts.isEmpty) {
        _showErrorSnackBar('No contacts available. Add some contacts first.');
        return;
      }
      
      // Set contacts as recipients
      ref.read(appControllerProvider.notifier).setRecipientsFromContacts(contacts);
      
      _showSuccessSnackBar('Loaded ${contacts.length} contact(s) as recipients');
    } catch (e) {
      _showErrorSnackBar('Failed to load contacts: ${e.toString()}');
    }
  }



  void _showSuccessSnackBar(String message) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = ref.watch(appControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Message Sent Successfully'),
        leading: IconButton(
          icon: const Icon(Icons.home),
          onPressed: () => context.go('/'),
        ),
        actions: [],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Message content
                  _buildMessageContent(appState, theme),
                  const SizedBox(height: 24),
                  
                  // Recipients
                  _buildRecipientsSection(appState, theme),
                  const SizedBox(height: 24),
                  
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          
          // Success status
          _buildSuccessStatus(appState, theme),
        ],
      ),
    );
  }

  Widget _buildMessageContent(AppState appState, ThemeData theme) {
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
                Expanded(
                  child: Text(
                    'Message Content',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (appState.isMessageEditable) ...[
                  Icon(
                    Icons.edit,
                    color: theme.colorScheme.primary,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Editable',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            
            if (appState.isMessageEditable) ...[
              TextFormField(
                controller: _messageController,
                readOnly: true,
                maxLines: 6,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'QR message content',
                  border: OutlineInputBorder(),
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: theme.colorScheme.outline.withOpacity(0.3),
                  ),
                ),
                child: Text(
                  _messageController.text.isEmpty 
                      ? 'No message content' 
                      : _messageController.text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: _messageController.text.isEmpty 
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurface,
                    fontStyle: _messageController.text.isEmpty ? FontStyle.italic : null,
                  ),
                ),
              ),
            ],
            
            const SizedBox(height: 8),
            Text(
              '${_messageController.text.length}/500 characters',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipientsSection(AppState appState, ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.people,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Recipients (${appState.recipients.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            ContactChipList(
              phoneNumbers: appState.recipients,
              maxVisible: 10,
            ),
            
            if (appState.recipients.isEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    CircularProgressIndicator.adaptive(),
                    SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        'Loading contacts...',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Theme.of(context).colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${appState.recipients.length} contact${appState.recipients.length == 1 ? '' : 's'}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }



  Widget _buildSuccessStatus(AppState appState, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withOpacity(0.1),
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.primary.withOpacity(0.2),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Message Successfully Sent',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Sent to ${appState.recipients.length} recipient${appState.recipients.length == 1 ? '' : 's'}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}