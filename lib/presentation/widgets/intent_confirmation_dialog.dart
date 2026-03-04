import 'package:flutter/material.dart';
import '../../data/models/app_usage_context.dart';

class IntentConfirmationDialog extends StatelessWidget {
  final String appName;
  final int durationMinutes;
  final Function(UsageIntent) onIntentSelected;

  const IntentConfirmationDialog({
    super.key,
    required this.appName,
    required this.durationMinutes,
    required this.onIntentSelected,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.help_outline, color: Colors.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Quick Check',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'You\'ve been on $appName for $durationMinutes ${durationMinutes == 1 ? 'minute' : 'minutes'}.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Text(
            'What are you doing?',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _IntentButton(
            icon: Icons.school,
            label: 'Studying',
            description: 'Research, study groups, learning',
            color: Colors.green,
            onTap: () {
              onIntentSelected(UsageIntent.study);
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 12),
          _IntentButton(
            icon: Icons.coffee,
            label: 'Taking a Break',
            description: 'Short break, relaxing',
            color: Colors.orange,
            onTap: () {
              onIntentSelected(UsageIntent.break_time);
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 12),
          _IntentButton(
            icon: Icons.videogame_asset,
            label: 'Distracted',
            description: 'Scrolling, entertainment',
            color: Colors.red,
            onTap: () {
              onIntentSelected(UsageIntent.distraction);
              Navigator.pop(context);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Dismiss'),
        ),
      ],
    );
  }

  static Future<UsageIntent?> show({
    required BuildContext context,
    required String appName,
    required int durationMinutes,
  }) async {
    UsageIntent? selectedIntent;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => IntentConfirmationDialog(
        appName: appName,
        durationMinutes: durationMinutes,
        onIntentSelected: (intent) {
          selectedIntent = intent;
        },
      ),
    );

    return selectedIntent;
  }
}

class _IntentButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final Color color;
  final VoidCallback onTap;

  const _IntentButton({
    required this.icon,
    required this.label,
    required this.description,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: color.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(12),
          color: color.withOpacity(0.05),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color, size: 16),
          ],
        ),
      ),
    );
  }
}
