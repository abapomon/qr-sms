import 'package:flutter/material.dart';

/// Widget to show SMS sending progress and status
class SmsProgressWidget extends StatelessWidget {
  final bool isSending;
  final int currentProgress;
  final int totalProgress;
  final String currentRecipient;
  final String? lastResult;

  const SmsProgressWidget({
    super.key,
    required this.isSending,
    required this.currentProgress,
    required this.totalProgress,
    required this.currentRecipient,
    this.lastResult,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    if (!isSending && lastResult == null) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSending) ...[
              Row(
                children: [
                  Icon(
                    Icons.sms,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Sending SMS Messages',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Progress bar
              LinearProgressIndicator(
                value: totalProgress > 0 ? currentProgress / totalProgress : 0,
                backgroundColor: theme.colorScheme.surfaceVariant,
                valueColor: AlwaysStoppedAnimation<Color>(
                  theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              
              // Progress text
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Progress: $currentProgress of $totalProgress',
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    '${totalProgress > 0 ? ((currentProgress / totalProgress) * 100).toInt() : 0}%',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              
              if (currentRecipient.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Current: $currentRecipient',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
            
            if (!isSending && lastResult != null) ...[
              Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'SMS Results',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                lastResult!,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}