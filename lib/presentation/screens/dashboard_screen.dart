import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/focus_gauge_widget.dart';
import '../widgets/quick_stats_card.dart';
import '../providers/dashboard_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final focusIndexAsync = ref.watch(focusIndexProvider);
    final todayTimeAsync = ref.watch(todayStudyTimeProvider);
    final weekTimeAsync = ref.watch(weekStudyTimeProvider);
    final streakAsync = ref.watch(currentStreakProvider);
    final sessionsAsync = ref.watch(recentSessionsProvider);
    final todaySessionCountAsync = ref.watch(todaySessionCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              // Navigate to notifications
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          // Invalidate all providers to refresh data
          ref.invalidate(focusIndexProvider);
          ref.invalidate(todayStudyTimeProvider);
          ref.invalidate(weekStudyTimeProvider);
          ref.invalidate(currentStreakProvider);
          ref.invalidate(recentSessionsProvider);
          ref.invalidate(todaySessionCountProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome message
              Text(
                'Welcome back!',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Here\'s your focus summary',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
              ),
              const SizedBox(height: 24),

              // Focus Index Gauge
              focusIndexAsync.when(
                data: (focusIndex) => FocusGaugeWidget(focusIndex: focusIndex),
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (_, __) => const FocusGaugeWidget(focusIndex: 0),
              ),
              const SizedBox(height: 24),

              // Quick Stats
              Row(
                children: [
                  Expanded(
                    child: todayTimeAsync.when(
                      data: (minutes) => QuickStatsCard(
                        title: 'Today',
                        value: _formatMinutes(minutes),
                        subtitle: 'Study time',
                        icon: Icons.timer_outlined,
                        color: Colors.blue,
                      ),
                      loading: () => const _LoadingCard(),
                      error: (_, __) => const QuickStatsCard(
                        title: 'Today',
                        value: '0m',
                        subtitle: 'Study time',
                        icon: Icons.timer_outlined,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: weekTimeAsync.when(
                      data: (minutes) => QuickStatsCard(
                        title: 'This Week',
                        value: _formatMinutes(minutes),
                        subtitle: 'Total focus',
                        icon: Icons.trending_up,
                        color: Colors.green,
                      ),
                      loading: () => const _LoadingCard(),
                      error: (_, __) => const QuickStatsCard(
                        title: 'This Week',
                        value: '0m',
                        subtitle: 'Total focus',
                        icon: Icons.trending_up,
                        color: Colors.green,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: todaySessionCountAsync.when(
                      data: (count) => QuickStatsCard(
                        title: 'Sessions',
                        value: count.toString(),
                        subtitle: 'Completed today',
                        icon: Icons.check_circle_outline,
                        color: Colors.purple,
                      ),
                      loading: () => const _LoadingCard(),
                      error: (_, __) => const QuickStatsCard(
                        title: 'Sessions',
                        value: '0',
                        subtitle: 'Completed today',
                        icon: Icons.check_circle_outline,
                        color: Colors.purple,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: streakAsync.when(
                      data: (streak) => QuickStatsCard(
                        title: 'Streak',
                        value: streak == 0 ? '-' : '$streak days',
                        subtitle: streak > 0 ? 'Keep it up!' : 'Start today!',
                        icon: Icons.local_fire_department,
                        color: Colors.orange,
                      ),
                      loading: () => const _LoadingCard(),
                      error: (_, __) => const QuickStatsCard(
                        title: 'Streak',
                        value: '-',
                        subtitle: 'Start today!',
                        icon: Icons.local_fire_department,
                        color: Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Recent Sessions
              Text(
                'Recent Sessions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              sessionsAsync.when(
                data: (sessions) {
                  if (sessions.isEmpty) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Icons.history, size: 48, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                                'No study sessions yet',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Start your first session to see it here!',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: sessions.take(5).map((session) {
                      final focusScore = (session.focusScore ?? 0).toInt();
                      final duration = session.durationMinutes ?? 0;
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildRecentSessionCard(
                          context,
                          'Study Session',
                          _formatMinutes(duration),
                          focusScore,
                          session.startTime,
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        'Error loading sessions',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentSessionCard(
    BuildContext context,
    String title,
    String duration,
    int focusScore,
    DateTime time,
  ) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getFocusColor(focusScore).withOpacity(0.2),
          child: Icon(
            Icons.school,
            color: _getFocusColor(focusScore),
          ),
        ),
        title: Text(title),
        subtitle: Text('${_formatTime(time)} • $duration'),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _getFocusColor(focusScore).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$focusScore',
            style: TextStyle(
              color: _getFocusColor(focusScore),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Color _getFocusColor(int score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.blue;
    if (score >= 40) return Colors.orange;
    return Colors.red;
  }

  String _formatTime(DateTime time) {
    final hour = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  String _formatMinutes(int minutes) {
    if (minutes < 60) {
      return '${minutes}m';
    }
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Container(
        height: 100,
        alignment: Alignment.center,
        child: const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
