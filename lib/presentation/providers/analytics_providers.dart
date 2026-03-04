import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../data/repositories/study_session_repository.dart';
import '../../data/repositories/app_usage_repository.dart';

/// Time period enum
enum TimePeriod { day, week, month, year }

/// Selected time period state
final selectedTimePeriodProvider = StateProvider<TimePeriod>((ref) => TimePeriod.week);

/// Repository providers
final _studySessionRepositoryProvider = Provider((ref) => StudySessionRepository());
final _appUsageRepositoryProvider = Provider((ref) => AppUsageRepository());

/// Focus trend data based on selected period
final focusTrendDataProvider = FutureProvider<List<FlSpot>>((ref) async {
  final period = ref.watch(selectedTimePeriodProvider);
  final repository = ref.watch(_studySessionRepositoryProvider);
  final now = DateTime.now();

  switch (period) {
    case TimePeriod.day:
      // Hourly breakdown for today
      final hourlyData = await repository.getHourlyBreakdown(now);
      return List.generate(24, (hour) {
        final minutes = hourlyData[hour] ?? 0;
        return FlSpot(hour.toDouble(), minutes.toDouble());
      });

    case TimePeriod.week:
      // Daily breakdown for last 7 days
      final startDate = now.subtract(const Duration(days: 6));
      final dailyData = await repository.getDailyBreakdown(startDate, now);
      
      final spots = <FlSpot>[];
      for (int i = 0; i < 7; i++) {
        final date = startDate.add(Duration(days: i));
        final dateKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        final minutes = dailyData[dateKey] ?? 0;
        spots.add(FlSpot(i.toDouble(), minutes.toDouble()));
      }
      return spots;

    case TimePeriod.month:
      // Daily breakdown for last 30 days
      final startDate = now.subtract(const Duration(days: 29));
      final dailyData = await repository.getDailyBreakdown(startDate, now);
      
      final spots = <FlSpot>[];
      for (int i = 0; i < 30; i++) {
        final date = startDate.add(Duration(days: i));
        final dateKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        final minutes = dailyData[dateKey] ?? 0;
        spots.add(FlSpot(i.toDouble(), minutes.toDouble()));
      }
      return spots;

    case TimePeriod.year:
      // Monthly breakdown for last 12 months
      final startDate = DateTime(now.year - 1, now.month, 1);
      final monthlyData = await repository.getMonthlyBreakdown(startDate, now);
      
      return List.generate(12, (index) {
        final month = ((now.month - 11 + index) % 12) + 1;
        final minutes = monthlyData[month] ?? 0;
        return FlSpot(index.toDouble(), minutes.toDouble());
      });
  }
});

/// Study time distribution data (bar chart)
final studyTimeDistributionProvider = FutureProvider<List<BarChartGroupData>>((ref) async {
  final period = ref.watch(selectedTimePeriodProvider);
  final repository = ref.watch(_studySessionRepositoryProvider);
  final now = DateTime.now();

  switch (period) {
    case TimePeriod.day:
      // Hourly for today
      final hourlyData = await repository.getHourlyBreakdown(now);
      return List.generate(24, (hour) {
        final minutes = hourlyData[hour] ?? 0;
        return BarChartGroupData(
          x: hour,
          barRods: [BarChartRodData(toY: minutes.toDouble(), color: const Color(0xFF2196F3))],
        );
      });

    case TimePeriod.week:
      // Daily for last 7 days
      final startDate = now.subtract(const Duration(days: 6));
      final dailyData = await repository.getDailyBreakdown(startDate, now);
      
      final groups = <BarChartGroupData>[];
      for (int i = 0; i < 7; i++) {
        final date = startDate.add(Duration(days: i));
        final dateKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        final minutes = dailyData[dateKey] ?? 0;
        groups.add(BarChartGroupData(
          x: i,
          barRods: [BarChartRodData(toY: minutes.toDouble(), color: const Color(0xFF2196F3))],
        ));
      }
      return groups;

    case TimePeriod.month:
      // Weekly aggregates for last 4 weeks
      final startDate = now.subtract(const Duration(days: 27));
      final dailyData = await repository.getDailyBreakdown(startDate, now);
      
      final weeklyData = <int, int>{};
      for (int i = 0; i < 28; i++) {
        final date = startDate.add(Duration(days: i));
        final dateKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        final week = i ~/ 7;
        weeklyData[week] = (weeklyData[week] ?? 0) + (dailyData[dateKey] ?? 0);
      }
      
      return List.generate(4, (week) {
        final minutes = weeklyData[week] ?? 0;
        return BarChartGroupData(
          x: week,
          barRods: [BarChartRodData(toY: minutes.toDouble(), color: const Color(0xFF2196F3))],
        );
      });

    case TimePeriod.year:
      // Monthly for last 12 months
      final startDate = DateTime(now.year - 1, now.month, 1);
      final monthlyData = await repository.getMonthlyBreakdown(startDate, now);
      
      return List.generate(12, (index) {
        final month = ((now.month - 11 + index) % 12) + 1;
        final minutes = monthlyData[month] ?? 0;
        return BarChartGroupData(
          x: index,
          barRods: [BarChartRodData(toY: minutes.toDouble(), color: const Color(0xFF2196F3))],
        );
      });
  }
});

/// Top apps usage data
final topAppsUsageProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final period = ref.watch(selectedTimePeriodProvider);
  final repository = ref.watch(_appUsageRepositoryProvider);
  final now = DateTime.now();

  DateTime startDate;
  switch (period) {
    case TimePeriod.day:
      startDate = DateTime(now.year, now.month, now.day);
      break;
    case TimePeriod.week:
      startDate = now.subtract(const Duration(days: 6));
      break;
    case TimePeriod.month:
      startDate = now.subtract(const Duration(days: 29));
      break;
    case TimePeriod.year:
      startDate = DateTime(now.year - 1, now.month, now.day);
      break;
  }

  return await repository.getTopAppsByUsage(startDate, now, limit: 5);
});
