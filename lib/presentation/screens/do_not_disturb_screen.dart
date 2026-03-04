import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/user_preferences.dart';

class DoNotDisturbScreen extends ConsumerStatefulWidget {
  const DoNotDisturbScreen({super.key});

  @override
  ConsumerState<DoNotDisturbScreen> createState() => _DoNotDisturbScreenState();
}

class _DoNotDisturbScreenState extends ConsumerState<DoNotDisturbScreen> {
  bool _isDndEnabled = false;
  DateTime? _startDate;
  DateTime? _endDate;
  Set<int> _selectedDays = {};

  @override
  void initState() {
    super.initState();
    _loadDndStatus();
  }

  Future<void> _loadDndStatus() async {
    final status = await UserPreferences.getDoNotDisturbStatus();
    setState(() {
      _isDndEnabled = status['enabled'] as bool;
      if (status['start_date'] != null) {
        _startDate = DateTime.parse(status['start_date'] as String);
      }
      if (status['end_date'] != null) {
        _endDate = DateTime.parse(status['end_date'] as String);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Do Not Disturb'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.do_not_disturb, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Do Not Disturb Mode',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      Switch(
                        value: _isDndEnabled,
                        onChanged: (value) async {
                          if (!value) {
                            await UserPreferences.disableDoNotDisturb();
                            setState(() {
                              _isDndEnabled = false;
                              _startDate = null;
                              _endDate = null;
                            });
                          } else {
                            setState(() => _isDndEnabled = value);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Disable all study notifications during leave days or weekends',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                ],
              ),
            ),
          ),
          if (_isDndEnabled) ...[
            const SizedBox(height: 24),
            Text(
              'Leave Period',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_today),
                title: const Text('Start Date'),
                subtitle: Text(_startDate != null
                    ? _formatDate(_startDate!)
                    : 'Not set'),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _startDate ?? DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) {
                    setState(() => _startDate = date);
                    if (_endDate != null) {
                      await UserPreferences.setDoNotDisturbPeriod(
                        startDate: _startDate!,
                        endDate: _endDate!,
                      );
                    }
                  }
                },
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_today),
                title: const Text('End Date'),
                subtitle: Text(_endDate != null
                    ? _formatDate(_endDate!)
                    : 'Not set'),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _endDate ?? (_startDate ?? DateTime.now()),
                    firstDate: _startDate ?? DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) {
                    setState(() => _endDate = date);
                    if (_startDate != null) {
                      await UserPreferences.setDoNotDisturbPeriod(
                        startDate: _startDate!,
                        endDate: _endDate!,
                      );
                    }
                  }
                },
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Or Select Days',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Disable notifications on:'),
                    const SizedBox(height: 12),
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
            ),
          ],
        ],
      ),
    );
  }

  void _toggleDay(int day) async {
    setState(() {
      if (_selectedDays.contains(day)) {
        _selectedDays.remove(day);
      } else {
        _selectedDays.add(day);
      }
    });
    
    if (_selectedDays.isNotEmpty) {
      await UserPreferences.setDoNotDisturbDays(_selectedDays.toList());
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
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
