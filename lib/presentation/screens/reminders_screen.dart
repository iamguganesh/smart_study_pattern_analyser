import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/reminder_model.dart';
import '../../data/services/reminder_service.dart';

// Provider for reminders list
final remindersProvider = FutureProvider<List<ReminderModel>>((ref) async {
  final service = ReminderService();
  return await service.getAllReminders();
});

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remindersAsync = ref.watch(remindersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Reminders'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddReminderDialog(context, ref),
            tooltip: 'Add Reminder',
          ),
        ],
      ),
      body: remindersAsync.when(
        data: (reminders) {
          if (reminders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.alarm_off,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No reminders yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => _showAddReminderDialog(context, ref),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Your First Reminder'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: reminders.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final reminder = reminders[index];
              return _ReminderCard(
                reminder: reminder,
                onToggle: () async {
                  final service = ReminderService();
                  await service.toggleReminder(
                    reminder.id!,
                    !reminder.isEnabled,
                  );
                  ref.invalidate(remindersProvider);
                },
                onDelete: () async {
                  final confirmed = await _confirmDelete(context);
                  if (confirmed == true) {
                    final service = ReminderService();
                    await service.deleteReminder(reminder.id!);
                    ref.invalidate(remindersProvider);
                  }
                },
                onEdit: () => _showEditReminderDialog(context, ref, reminder),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text('Error loading reminders: $error'),
        ),
      ),
    );
  }

  Future<void> _showAddReminderDialog(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<ReminderModel>(
      context: context,
      builder: (context) => const _AddReminderDialog(),
    );

    if (result != null) {
      final service = ReminderService();
      await service.createReminder(result);
      ref.invalidate(remindersProvider);
    }
  }

  Future<void> _showEditReminderDialog(
    BuildContext context,
    WidgetRef ref,
    ReminderModel reminder,
  ) async {
    final result = await showDialog<ReminderModel>(
      context: context,
      builder: (context) => _AddReminderDialog(reminder: reminder),
    );

    if (result != null) {
      final service = ReminderService();
      await service.updateReminder(result);
      ref.invalidate(remindersProvider);
    }
  }

  Future<bool?> _confirmDelete(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Reminder'),
        content: const Text('Are you sure you want to delete this reminder?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final ReminderModel reminder;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _ReminderCard({
    required this.reminder,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          Icons.alarm,
          color: reminder.isEnabled ? Colors.blue : Colors.grey,
        ),
        title: Text(
          reminder.title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: reminder.isEnabled ? null : Colors.grey,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(reminder.getFormattedTime()),
            if (reminder.notifyEarly)
              const Text(
                '⏰ Notifies 2 minutes early',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            Text(
              reminder.getFormattedRepeatDays(),
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: reminder.isEnabled,
              onChanged: (_) => onToggle(),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  onEdit();
                } else if (value == 'delete') {
                  onDelete();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }
}

class _AddReminderDialog extends StatefulWidget {
  final ReminderModel? reminder;

  const _AddReminderDialog({this.reminder});

  @override
  State<_AddReminderDialog> createState() => _AddReminderDialogState();
}

class _AddReminderDialogState extends State<_AddReminderDialog> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TimeOfDay _selectedTime;
  late bool _notifyEarly;
  late Set<int> _selectedDays;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.reminder?.title ?? '');
    _descriptionController = TextEditingController(text: widget.reminder?.description ?? '');
    _selectedTime = widget.reminder != null
        ? TimeOfDay.fromDateTime(widget.reminder!.scheduledTime)
        : const TimeOfDay(hour: 19, minute: 0); // Default 7 PM
    _notifyEarly = widget.reminder?.notifyEarly ?? true;
    _selectedDays = widget.reminder?.repeatDays.toSet() ?? {};
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.reminder == null ? 'Add Reminder' : 'Edit Reminder'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'Study Session',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'Focus on math homework',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.access_time),
              title: const Text('Time'),
              subtitle: Text(_selectedTime.format(context)),
              onTap: () async {
                final time = await showTimePicker(
                  context: context,
                  initialTime: _selectedTime,
                );
                if (time != null) {
                  setState(() => _selectedTime = time);
                }
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Notify 2 minutes early'),
              value: _notifyEarly,
              onChanged: (value) => setState(() => _notifyEarly = value),
            ),
            const SizedBox(height: 8),
            const Text('Repeat on:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _DayChip(day: 0, label: 'Sun', selected: _selectedDays.contains(0), onToggle: _toggleDay),
                _DayChip(day: 1, label: 'Mon', selected: _selectedDays.contains(1), onToggle: _toggleDay),
                _DayChip(day: 2, label: 'Tue', selected: _selectedDays.contains(2), onToggle: _toggleDay),
                _DayChip(day: 3, label: 'Wed', selected: _selectedDays.contains(3), onToggle: _toggleDay),
                _DayChip(day: 4, label: 'Thu', selected: _selectedDays.contains(4), onToggle: _toggleDay),
                _DayChip(day: 5, label: 'Fri', selected: _selectedDays.contains(5), onToggle: _toggleDay),
                _DayChip(day: 6, label: 'Sat', selected: _selectedDays.contains(6), onToggle: _toggleDay),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveReminder,
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _toggleDay(int day) {
    setState(() {
      if (_selectedDays.contains(day)) {
        _selectedDays.remove(day);
      } else {
        _selectedDays.add(day);
      }
    });
  }

  void _saveReminder() {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title')),
      );
      return;
    }

    final now = DateTime.now();
    final scheduledTime = DateTime(
      now.year,
      now.month,
      now.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final reminder = ReminderModel(
      id: widget.reminder?.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      scheduledTime: scheduledTime,
      isEnabled: widget.reminder?.isEnabled ?? true,
      repeatDays: _selectedDays.toList()..sort(),
      notifyEarly: _notifyEarly,
      createdAt: widget.reminder?.createdAt ?? DateTime.now(),
    );

    Navigator.pop(context, reminder);
  }
}

class _DayChip extends StatelessWidget {
  final int day;
  final String label;
  final bool selected;
  final Function(int) onToggle;

  const _DayChip({
    required this.day,
    required this.label,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onToggle(day),
    );
  }
}
