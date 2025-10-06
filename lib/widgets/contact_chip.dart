import 'package:flutter/material.dart';

/// Custom chip widget for displaying and managing contacts
class ContactChip extends StatelessWidget {
  /// The contact's phone number to display
  final String phoneNumber;
  
  /// The contact's name (optional)
  final String? name;
  
  /// Callback when the chip is deleted
  final VoidCallback? onDeleted;
  
  /// Whether the chip is selected
  final bool isSelected;
  
  /// Callback when the chip is tapped
  final VoidCallback? onTap;

  const ContactChip({
    super.key,
    required this.phoneNumber,
    this.name,
    this.onDeleted,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayText = name != null ? '$name ($phoneNumber)' : phoneNumber;
    
    return Padding(
      padding: const EdgeInsets.only(right: 8.0, bottom: 8.0),
      child: FilterChip(
        label: Text(
          displayText,
          style: TextStyle(
            color: isSelected
                ? theme.colorScheme.onSecondaryContainer
                : theme.colorScheme.onSurfaceVariant,
            fontSize: 14,
          ),
        ),
        selected: isSelected,
        onSelected: onTap != null ? (_) => onTap!() : null,
        deleteIcon: onDeleted != null
            ? Icon(
                Icons.close,
                size: 18,
                color: theme.colorScheme.error,
              )
            : null,
        onDeleted: onDeleted,
        backgroundColor: theme.colorScheme.surfaceVariant,
        selectedColor: theme.colorScheme.secondaryContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isSelected
                ? theme.colorScheme.secondary
                : theme.colorScheme.outline,
            width: 1,
          ),
        ),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

/// Widget for displaying a list of contact chips in a wrap layout
class ContactChipList extends StatelessWidget {
  /// List of phone numbers to display as chips
  final List<String> phoneNumbers;
  
  /// Map of phone numbers to contact names (optional)
  final Map<String, String>? contactNames;
  
  /// Callback when a chip is deleted
  final ValueChanged<String>? onDeleted;
  
  /// List of selected phone numbers
  final List<String> selectedNumbers;
  
  /// Callback when a chip is tapped
  final ValueChanged<String>? onTap;
  
  /// Maximum number of chips to show before collapsing
  final int? maxVisible;

  const ContactChipList({
    super.key,
    required this.phoneNumbers,
    this.contactNames,
    this.onDeleted,
    this.selectedNumbers = const [],
    this.onTap,
    this.maxVisible,
  });

  @override
  Widget build(BuildContext context) {
    if (phoneNumbers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.5),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.info_outline,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'No recipients added yet',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final displayNumbers = maxVisible != null && phoneNumbers.length > maxVisible!
        ? phoneNumbers.take(maxVisible!).toList()
        : phoneNumbers;
    
    final hiddenCount = maxVisible != null && phoneNumbers.length > maxVisible!
        ? phoneNumbers.length - maxVisible!
        : 0;

    return Wrap(
      children: [
        ...displayNumbers.map((phoneNumber) {
          final name = contactNames?[phoneNumber];
          final isSelected = selectedNumbers.contains(phoneNumber);
          
          return ContactChip(
            phoneNumber: phoneNumber,
            name: name,
            isSelected: isSelected,
            onDeleted: onDeleted != null ? () => onDeleted!(phoneNumber) : null,
            onTap: onTap != null ? () => onTap!(phoneNumber) : null,
          );
        }),
        if (hiddenCount > 0)
          Padding(
            padding: const EdgeInsets.only(right: 8.0, bottom: 8.0),
            child: Chip(
              label: Text(
                '+$hiddenCount more',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              backgroundColor: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.5),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
      ],
    );
  }
}

/// Specialized chip for adding new contacts
class AddContactChip extends StatelessWidget {
  /// Callback when the add chip is tapped
  final VoidCallback? onTap;
  
  /// Text to display on the chip
  final String text;

  const AddContactChip({
    super.key,
    this.onTap,
    this.text = 'Add Contact',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Padding(
      padding: const EdgeInsets.only(right: 8.0, bottom: 8.0),
      child: ActionChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.add,
              size: 16,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        onPressed: onTap,
        backgroundColor: theme.colorScheme.primaryContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: theme.colorScheme.primary,
            width: 1,
          ),
        ),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}