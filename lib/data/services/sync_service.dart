import 'dart:convert';
import 'package:intl/intl.dart';
import 'api_service.dart';
import 'auth_service.dart';
import '../repositories/study_session_repository.dart';

/// Service for syncing local data with the backend
class SyncService {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();
  
  final StudySessionRepository _sessionRepo = StudySessionRepository();
  
  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    return await _authService.isLoggedIn();
  }
  
  /// Sync all data to backend
  Future<SyncResult> syncAll() async {
    if (!await isLoggedIn()) {
      return SyncResult(success: false, message: 'Not logged in');
    }
    
    try {
      // For now, only sync study sessions
      await syncSessions();
      
      return SyncResult(success: true, message: 'Sync completed successfully');
    } catch (e) {
      return SyncResult(success: false, message: 'Sync failed: $e');
    }
  }
  
  /// Sync study sessions to backend
  Future<void> syncSessions() async {
    // Get all local sessions
    final sessions = await _sessionRepo.getAllSessions();
    
    for (final session in sessions) {
      try {
        // Convert to API format
        final data = {
          'start_time': session.startTime.toIso8601String(),
          'end_time': session.endTime?.toIso8601String(),
          'duration_minutes': session.durationMinutes,
          'planned_duration_minutes': session.plannedDurationMinutes,
          'break_duration_minutes': session.breakDurationMinutes,
          'status': session.status,
          'focus_score': session.focusScore,
          'distraction_count': session.distractionCount,
          'app_switch_count': session.appSwitchCount,
        };
        
        // Upload to backend
        await _apiService.post('/api/sessions', data);
      } catch (e) {
        print('Failed to sync session ${session.id}: $e');
      }
    }
  }
}

/// Result of a sync operation
class SyncResult {
  final bool success;
  final String message;
  
  SyncResult({required this.success, required this.message});
}
