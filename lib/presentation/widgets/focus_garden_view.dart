import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/focus_metric_model.dart';
import '../../data/repositories/focus_metric_repository.dart';
import 'focus_tree_widget.dart';

final focusGardenDataProvider = FutureProvider<List<DayFocusData>>((ref) async {
  final repository = FocusMetricRepository();
  final now = DateTime.now();
  final List<DayFocusData> data = [];

  // Get last 14 days of data
  for (int i = 13; i >= 0; i--) {
    final date = now.subtract(Duration(days: i));
    
    try {
      final metric = await repository.getMetricByDate(date);
      data.add(DayFocusData(
        date: date,
        focusMinutes: metric?.totalStudyMinutes ?? 0,
      ));
    } catch (e) {
      // No data for this day
      data.add(DayFocusData(date: date, focusMinutes: 0));
    }
  }

  return data;
});

class DayFocusData {
  final DateTime date;
  final int focusMinutes;

  DayFocusData({required this.date, required this.focusMinutes});
}

class FocusGardenView extends ConsumerWidget {
  const FocusGardenView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gardenDataAsync = ref.watch(focusGardenDataProvider);

    return gardenDataAsync.when(
      data: (dayData) {
        if (dayData.isEmpty) {
          return const SizedBox.shrink();
        }

        final now = DateTime.now();
        final totalMinutes = dayData.fold<int>(0, (sum, day) => sum + day.focusMinutes);
        final avgMinutes = totalMinutes ~/ dayData.length;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Focus Garden',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Last 14 days • Avg: ${avgMinutes}m/day',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey[600],
                              ),
                        ),
                      ],
                    ),
                    Icon(
                      Icons.park,
                      color: Colors.green[700],
                      size: 28,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Growth legend
                _buildGrowthLegend(context),
                const SizedBox(height: 16),
                // Scrollable garden
                SizedBox(
                  height: 140,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: dayData.length,
                    itemBuilder: (context, index) {
                      final day = dayData[index];
                      final isToday = day.date.year == now.year &&
                          day.date.month == now.month &&
                          day.date.day == now.day;

                      return FocusTreeWidget(
                        focusMinutes: day.focusMinutes,
                        date: day.date,
                        isToday: isToday,
                        onTap: () => _showDayDetails(context, day),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
      loading: () => Card(
        child: Container(
          height: 200,
          alignment: Alignment.center,
          child: const CircularProgressIndicator(),
        ),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildGrowthLegend(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildLegendItem('🌱', '0-15m', context),
          _buildLegendItem('🌿', '16-30m', context),
          _buildLegendItem('🪴', '31-60m', context),
          _buildLegendItem('🌲', '61-120m', context),
          _buildLegendItem('🌳', '121m+', context),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String emoji, String label, BuildContext context) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 9),
        ),
      ],
    );
  }

  void _showDayDetails(BuildContext context, DayFocusData day) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${_getMonthName(day.date.month)} ${day.date.day}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.timer, color: Colors.blue[700]),
                const SizedBox(width: 8),
                Text(
                  'Focus Time: ${day.focusMinutes} minutes',
                  style: const TextStyle(fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.park, color: Colors.green[700]),
                const SizedBox(width: 8),
                Text(
                  _getGrowthDescription(day.focusMinutes),
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _getGrowthDescription(int minutes) {
    if (minutes == 0) return 'No growth yet';
    if (minutes <= 15) return 'Seedling stage 🌱';
    if (minutes <= 30) return 'Young plant 🌿';
    if (minutes <= 60) return 'Growing bush 🪴';
    if (minutes <= 120) return 'Small tree 🌲';
    return 'Mighty tree! 🌳';
  }

  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }
}
