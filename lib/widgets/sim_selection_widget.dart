import 'package:flutter/material.dart';
import '../core/services/native_sms_service.dart';

/// Widget for selecting a SIM card to use for SMS sending
class SimSelectionWidget extends StatefulWidget {
  final SimInfo? selectedSim;
  final Function(SimInfo?) onSimSelected;
  final bool enabled;

  const SimSelectionWidget({
    super.key,
    this.selectedSim,
    required this.onSimSelected,
    this.enabled = true,
  });

  @override
  State<SimSelectionWidget> createState() => _SimSelectionWidgetState();
}

class _SimSelectionWidgetState extends State<SimSelectionWidget> {
  List<SimInfo> _availableSims = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAvailableSims();
  }

  Future<void> _loadAvailableSims() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final sims = await NativeSmsService.getAvailableSims();
      
      setState(() {
        _availableSims = sims;
        _isLoading = false;
        
        // Auto-select first SIM if none selected and SIMs available
        if (widget.selectedSim == null && sims.isNotEmpty) {
          widget.onSimSelected(sims.first);
        }
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load SIM information: $e';
        _isLoading = false;
      });
    }
  }

  void _showSimSelectionDialog() {
    showDialog<SimInfo>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select SIM Card'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _availableSims.map((sim) {
                return ListTile(
                  leading: CircleAvatar(
                    child: Text('${sim.slot + 1}'),
                  ),
                  title: Text(sim.displayName),
                  subtitle: Text(sim.description),
                  trailing: widget.selectedSim?.slot == sim.slot
                      ? const Icon(Icons.check, color: Colors.green)
                      : null,
                  onTap: () {
                    Navigator.of(context).pop(sim);
                  },
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    ).then((selectedSim) {
      if (selectedSim != null) {
        widget.onSimSelected(selectedSim);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Text(
                'Loading SIM information...',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    color: theme.colorScheme.error,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'SIM Error',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _loadAvailableSims,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.sim_card,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'SIM Card Selection',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            if (_availableSims.length == 1) ...[
              // Single SIM device
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      child: Text('${_availableSims.first.slot + 1}'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _availableSims.first.displayName,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _availableSims.first.description,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.check_circle,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Dual SIM device
              InkWell(
                onTap: widget.enabled ? _showSimSelectionDialog : null,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outline),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        child: Text('${(widget.selectedSim?.slot ?? 0) + 1}'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.selectedSim?.displayName ?? 'Select SIM',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              widget.selectedSim?.description ?? 
                                  '${_availableSims.length} SIM cards available',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_drop_down,
                        color: widget.enabled 
                            ? theme.colorScheme.onSurface 
                            : theme.colorScheme.onSurface.withOpacity(0.5),
                      ),
                    ],
                  ),
                ),
              ),
              
              if (_availableSims.length > 1) ...[
                const SizedBox(height: 8),
                Text(
                  'Tap to choose between ${_availableSims.length} available SIM cards',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}