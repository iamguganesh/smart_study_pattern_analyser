import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class UserPreferences {
  static const String _keyDoNotDisturb = 'do_not_disturb';
  static const String _keyDndStartDate = 'dnd_start_date';
  static const String _keyDndEndDate = 'dnd_end_date';
  static const String _keyDndDays = 'dnd_days'; // For recurring (weekends)

  /// Check if Do Not Disturb mode is active
  static Future<bool> isDoNotDisturbActive() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Check if DND is enabled
    final isDndEnabled = prefs.getBool(_keyDoNotDisturb) ?? false;
    if (!isDndEnabled) return false;

    // Check if within DND date range
    final startDateStr = prefs.getString(_keyDndStartDate);
    final endDateStr = prefs.getString(_keyDndEndDate);
    
    if (startDateStr != null && endDateStr != null) {
      final now = DateTime.now();
      final startDate = DateTime.parse(startDateStr);
      final endDate = DateTime.parse(endDateStr);
      
      if (now.isAfter(startDate) && now.isBefore(endDate)) {
        return true; // Within leave period
      }
    }

    // Check if today is a DND day (e.g., weekends)
    final dndDaysStr = prefs.getString(_keyDndDays);
    if (dndDaysStr != null) {
      final dndDays = (jsonDecode(dndDaysStr) as List<dynamic>)
          .map((e) => e as int)
          .toList();
      
      final today = DateTime.now().weekday % 7; // 0=Sunday
      if (dndDays.contains(today)) {
        return true; // Today is a DND day
      }
    }

    return false;
  }

  /// Enable DND for a date range (leave days)
  static Future<void> setDoNotDisturbPeriod({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDoNotDisturb, true);
    await prefs.setString(_keyDndStartDate, startDate.toIso8601String());
    await prefs.setString(_keyDndEndDate, endDate.toIso8601String());
  }

  /// Enable DND for specific days (e.g., weekends)
  static Future<void> setDoNotDisturbDays(List<int> days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDoNotDisturb, true);
    await prefs.setString(_keyDndDays, jsonEncode(days));
  }

  /// Disable DND mode
  static Future<void> disableDoNotDisturb() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDoNotDisturb, false);
    await prefs.remove(_keyDndStartDate);
    await prefs.remove(_keyDndEndDate);
    await prefs.remove(_keyDndDays);
  }

  /// Get DND status details
  static Future<Map<String, dynamic>> getDoNotDisturbStatus() async {
    final prefs = await SharedPreferences.getInstance();
    
    return {
      'enabled': prefs.getBool(_keyDoNotDisturb) ?? false,
      'start_date': prefs.getString(_keyDndStartDate),
      'end_date': prefs.getString(_keyDndEndDate),
      'dnd_days': prefs.getString(_keyDndDays),
    };
  }
}
