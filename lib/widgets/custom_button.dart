import 'package:flutter/material.dart';

/// Custom button widget following Material 3 design principles
class CustomButton extends StatelessWidget {
  /// The text to display on the button
  final String text;
  
  /// Callback function when button is pressed
  final VoidCallback? onPressed;
  
  /// Icon to display alongside text (optional)
  final IconData? icon;
  
  /// Button variant - primary, secondary, or outlined
  final ButtonVariant variant;
  
  /// Whether the button is in loading state
  final bool isLoading;
  
  /// Whether the button should expand to full width
  final bool fullWidth;

  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.variant = ButtonVariant.primary,
    this.isLoading = false,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget button;
    
    switch (variant) {
      case ButtonVariant.primary:
        button = _buildFilledButton(context);
        break;
      case ButtonVariant.secondary:
        button = _buildElevatedButton(context);
        break;
      case ButtonVariant.outlined:
        button = _buildOutlinedButton(context);
        break;
    }
    
    if (fullWidth) {
      return SizedBox(
        width: double.infinity,
        child: button,
      );
    }
    
    return button;
  }

  Widget _buildFilledButton(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      child: _buildButtonContent(context),
    );
  }

  Widget _buildElevatedButton(BuildContext context) {
    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      child: _buildButtonContent(context),
    );
  }

  Widget _buildOutlinedButton(BuildContext context) {
    return OutlinedButton(
      onPressed: isLoading ? null : onPressed,
      child: _buildButtonContent(context),
    );
  }

  Widget _buildButtonContent(BuildContext context) {
    if (isLoading) {
      return const SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
        ),
      );
    }
    
    if (icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }
    
    return Text(text);
  }
}

/// Button variants for different use cases
enum ButtonVariant {
  /// Primary filled button for main actions
  primary,
  
  /// Secondary elevated button for secondary actions
  secondary,
  
  /// Outlined button for tertiary actions
  outlined,
}