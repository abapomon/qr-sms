import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/contact.dart';
import '../providers/contact_provider.dart';

class ContactFormDialog extends ConsumerStatefulWidget {
  final Contact? contact; // null for add, existing contact for edit
  final VoidCallback? onSaved;

  const ContactFormDialog({
    super.key,
    this.contact,
    this.onSaved,
  });

  @override
  ConsumerState<ContactFormDialog> createState() => _ContactFormDialogState();
}

class _ContactFormDialogState extends ConsumerState<ContactFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.contact?.name ?? '');
    _phoneController = TextEditingController(text: widget.contact?.phoneNumber ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  bool get _isEditing => widget.contact != null;

  String get _dialogTitle => _isEditing ? 'Edit Contact' : 'Add Contact';
  String get _submitButtonText => _isEditing ? 'Update' : 'Add';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return AlertDialog(
      title: Text(_dialogTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Name field
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Name *',
                  hintText: 'Enter contact name',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Name is required';
                  }
                  if (value.trim().length < 2) {
                    return 'Name must be at least 2 characters';
                  }
                  return null;
                },
                enabled: !_isLoading,
              ),
              const SizedBox(height: 16),
              
              // Phone number field
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone Number *',
                  hintText: 'Enter phone number',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s\(\)]')),
                ],
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Phone number is required';
                  }
                  
                  final cleanPhone = value.replaceAll(RegExp(r'[^\d+]'), '');
                  if (cleanPhone.length < 10) {
                    return 'Phone number must be at least 10 digits';
                  }
                  
                  if (!RegExp(r'^(\+?[0-9]{10,15})$').hasMatch(cleanPhone)) {
                    return 'Please enter a valid phone number';
                  }
                  
                  return null;
                },
                enabled: !_isLoading,
              ),
              const SizedBox(height: 8),
              
              // Help text
              Text(
                'Format: +1234567890 or 1234567890',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        // Cancel button
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        
        // Submit button
        FilledButton(
          onPressed: _isLoading ? null : _submitForm,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_submitButtonText),
        ),
      ],
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final name = _nameController.text.trim();
      final phoneNumber = _phoneController.text.replaceAll(RegExp(r'[^\d+]'), '');

      // Check for duplicate phone number
      final isDuplicate = await ref.read(contactListProvider.notifier)
          .phoneNumberExists(phoneNumber, excludeContactId: widget.contact?.id);

      if (isDuplicate) {
        if (mounted) {
          _showError('This phone number already exists');
        }
        return;
      }

      bool success;
      if (_isEditing) {
        // Update existing contact
        final updatedContact = widget.contact!.copyWith(
          name: name,
          phoneNumber: phoneNumber,
        );
        success = await ref.read(contactListProvider.notifier).updateContact(updatedContact);
      } else {
        // Add new contact
        success = await ref.read(contactListProvider.notifier).addContact(
          name: name,
          phoneNumber: phoneNumber,
        );
      }

      if (mounted) {
        if (success) {
          Navigator.of(context).pop();
          widget.onSaved?.call();
          _showSuccess(_isEditing ? 'Contact updated successfully' : 'Contact added successfully');
        } else {
          _showError(_isEditing ? 'Failed to update contact' : 'Failed to add contact');
        }
      }
    } catch (error) {
      if (mounted) {
        _showError('An error occurred: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

// Helper function to show the contact form dialog
Future<void> showContactFormDialog({
  required BuildContext context,
  Contact? contact,
  VoidCallback? onSaved,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => ContactFormDialog(
      contact: contact,
      onSaved: onSaved,
    ),
  );
}