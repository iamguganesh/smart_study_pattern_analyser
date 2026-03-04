import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/analytics_providers.dart';
import '../widgets/focus_garden_view.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedPeriod = ref.watch(selectedTimePeriodProvider);
    final focusTrendAsync = ref.watch(focusTrendDataProvider);
    final distributionAsync = ref.watch(studyTimeDistributionProvider);
    final topAppsAsync = ref.watch(topAppsUsageProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Time Range Selector
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<TimePeriod>(
                    segments: const [
                      ButtonSegment(value: TimePeriod.day, label: Text('Day')),
                      ButtonSegment(value: TimePeriod.week, label: Text('Week')),
                      ButtonSegment(value: TimePeriod.month, label: Text('Month')),
                      ButtonSegment(value: TimePeriod.year, label: Text('Year')),
                    ],
                    selected: {selectedPeriod},
                    onSelectionChanged: (Set<TimePeriod> selection) {
                      ref.read(selectedTimePeriodProvider.notifier).state = selection.first;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Focus Garden
            const FocusGardenView(),
            const SizedBox(height: 24),

            // Focus Trend Chart
            Text(
              'Focus Trend',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  height: 200,
                  child: focusTrendAsync.when(
                    data: (spots) {
                      if (spots.isEmpty || spots.every((spot) => spot.y == 0)) {
                        return const Center(child: Text('No data available'));
                      }
                      
                      return LineChart(
                        LineChartData(
                          gridData: FlGridData(show: true),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                                getTitlesWidget: (value, meta) {
                                  return Text('${value.toInt()}m', style: const TextStyle(fontSize: 10));
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    _getBottomLabel(value.toInt(), selectedPeriod),
                                    style: const TextStyle(fontSize: 10),
                                  );
                                },
                              ),
                            ),
                            rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          lineBarsData: [
                            LineChartBarData(
                              spots: spots,
                              isCurved: true,
                              color: Colors.blue,
                              barWidth: 3,
                              dotData: FlDotData(show: spots.length <= 12),
                              belowBarData: BarAreaData(
                                show: true,
                                color: Colors.blue.withOpacity(0.1),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (_, __) => const Center(child: Text('Error loading data')),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Study Time Distribution
            Text(
              'Study Time Distribution',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  height: 200,
                  child: distributionAsync.when(
                    data: (barGroups) {
                      if (barGroups.isEmpty || barGroups.every((g) => g.barRods.first.toY == 0)) {
                        return const Center(child: Text('No data available'));
                      }

                      final maxY = barGroups.map((g) => g.barRods.first.toY).reduce((a, b) => a > b ? a : b);
                      
                      return BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: maxY * 1.2,
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                                getTitlesWidget: (value, meta) {
                                  return Text('${value.toInt()}m', style: const TextStyle(fontSize: 10));
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    _getBottomLabel(value.toInt(), selectedPeriod),
                                    style: const TextStyle(fontSize: 10),
                                  );
                                },
                              ),
                            ),
                            rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          barGroups: barGroups,
                        ),
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (_, __) => const Center(child: Text('Error loading data')),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // App Usage Breakdown
            Text(
              'Top Apps Used',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            topAppsAsync.when(
              data: (apps) {
                if (apps.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No app usage data available',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ),
                    ),
                  );
                }

                final totalSeconds = apps.fold<int>(
                  0,
                  (sum, app) => sum + ((app['total_seconds'] as int?) ?? 0),
                );

                return Column(
                  children: apps.map((app) {
                    final appName = app['app_name'] as String? ?? app['package_name'] as String;
                    final seconds = (app['total_seconds'] as int?) ?? 0;
                    final duration = _formatDuration(seconds);
                    final progress = totalSeconds > 0 ? seconds / totalSeconds : 0.0;
                    final color = _getAppColor(apps.indexOf(app));

                    return _buildAppUsageItem(appName, duration, progress, color);
                  }).toList(),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'Error loading app usage data',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getBottomLabel(int value, TimePeriod period) {
    switch (period) {
      case TimePeriod.day:
        // Hours: 0, 6, 12, 18
        if (value % 6 == 0) return '${value}h';
        return '';
      case TimePeriod.week:
        const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        return value >= 0 && value < days.length ? days[value] : '';
      case TimePeriod.month:
        // Weeks: W1, W2, W3, W4
        return 'W${value + 1}';
      case TimePeriod.year:
        const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
        return value >= 0 && value < months.length ? months[value] : '';
    }
  }

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    
    if (hours > 0) {
      return minutes > 0 ? '${hours}h ${minutes}m' : '${hours}h';
    }
    return '${minutes}m';
  }

  Color _getAppColor(int index) {
    const colors = [
      Colors.blue,
      Colors.purple,
      Colors.orange,
      Colors.green,
      Colors.red,
    ];
    return colors[index % colors.length];
  }

  Widget _buildAppUsageItem(String appName, String duration, double progress, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  appName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  duration,
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              backgroundColor: color.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ],
        ),
      ),
    );
  }
}
