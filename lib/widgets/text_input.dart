import 'package:flutter/material.dart';

/// Custom text input widget following Material 3 design principles
class TextInput extends StatelessWidget {
  /// Label text for the input field
  final String label;
  
  /// Hint text to show when field is empty
  final String? hint;
  
  /// Current value of the text field
  final String? value;
  
  /// Callback when text changes
  final ValueChanged<String>? onChanged;
  
  /// Callback when form is submitted
  final VoidCallback? onSubmitted;
  
  /// Whether the field is required
  final bool isRequired;
  
  /// Whether the field is read-only
  final bool readOnly;
  
  /// Maximum number of lines (null for single line)
  final int? maxLines;
  
  /// Maximum number of characters
  final int? maxLength;
  
  /// Prefix icon for the field
  final IconData? prefixIcon;
  
  /// Suffix icon for the field
  final IconData? suffixIcon;
  
  /// Callback for suffix icon tap
  final VoidCallback? onSuffixIconTap;
  
  /// Error text to display
  final String? errorText;
  
  /// Text input type
  final TextInputType keyboardType;
  
  /// Text input action
  final TextInputAction textInputAction;

  const TextInput({
    super.key,
    required this.label,
    this.hint,
    this.value,
    this.onChanged,
    this.onSubmitted,
    this.isRequired = false,
    this.readOnly = false,
    this.maxLines = 1,
    this.maxLength,
    this.prefixIcon,
    this.suffixIcon,
    this.onSuffixIconTap,
    this.errorText,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.done,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          initialValue: value,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted != null ? (_) => onSubmitted!() : null,
          readOnly: readOnly,
          maxLines: maxLines,
          maxLength: maxLength,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          decoration: InputDecoration(
            labelText: isRequired ? '$label *' : label,
            hintText: hint,
            prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
            suffixIcon: suffixIcon != null
                ? IconButton(
                    icon: Icon(suffixIcon),
                    onPressed: onSuffixIconTap,
                  )
                : null,
            errorText: errorText,
            counterText: maxLength != null ? null : '',
          ),
          validator: isRequired
              ? (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '$label is required';
                  }
                  return null;
                }
              : null,
        ),
      ],
    );
  }
}

/// Specialized text input for phone numbers
class PhoneNumberInput extends StatelessWidget {
  /// Current value of the phone number field
  final String? value;
  
  /// Callback when phone number changes
  final ValueChanged<String>? onChanged;
  
  /// Callback when form is submitted
  final VoidCallback? onSubmitted;
  
  /// Error text to display
  final String? errorText;

  const PhoneNumberInput({
    super.key,
    this.value,
    this.onChanged,
    this.onSubmitted,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return TextInput(
      label: 'Phone Number',
      hint: '+1234567890',
      value: value,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      prefixIcon: Icons.phone,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      errorText: errorText,
      isRequired: true,
    );
  }
}

/// Specialized text input for message content
class MessageInput extends StatelessWidget {
  /// Current value of the message field
  final String? value;
  
  /// Callback when message changes
  final ValueChanged<String>? onChanged;
  
  /// Whether the field is read-only
  final bool readOnly;
  
  /// Error text to display
  final String? errorText;

  const MessageInput({
    super.key,
    this.value,
    this.onChanged,
    this.readOnly = false,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return TextInput(
      label: 'Message',
      hint: 'Enter your message here...',
      value: value,
      onChanged: onChanged,
      readOnly: readOnly,
      maxLines: 5,
      maxLength: 500,
      prefixIcon: Icons.message,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      errorText: errorText,
      isRequired: true,
    );
  }
}