import 'dart:async';
import 'dart:io' show Platform;
import '../../core/constants/app_constants.dart';
import '../../data/models/study_session_model.dart';
import '../../data/models/distraction_event_model.dart';
import '../../data/repositories/study_session_repository.dart';
import '../../data/repositories/allowed_app_repository.dart';
import '../../data/repositories/blocked_app_repository.dart';
import '../../data/repositories/distraction_event_repository.dart';
import '../../platform/usage_stats_channel.dart';
import 'focus_score_calculator.dart';

class StudySessionManager {
  final StudySessionRepository _repository = StudySessionRepository();
  final AllowedAppRepository _allowedAppRepository = AllowedAppRepository();
  final BlockedAppRepository _blockedAppRepository = BlockedAppRepository();
  final DistractionEventRepository _distractionRepository = DistractionEventRepository();
  final UsageStatsChannel _usageStatsChannel = UsageStatsChannel();
  
  StudySessionModel? _currentSession;
  Timer? _sessionTimer;
  Timer? _breakTimer;
  Timer? _blockingTimer;
  Timer? _monitoringTimer;
  bool _isPaused = false;
  int _pausedRemainingSeconds = 0;
  String? _lastForegroundApp;
  
  StreamController<StudySessionModel?> _sessionController = StreamController<StudySessionModel?>.broadcast();
  StreamController<int> _timerController = StreamController<int>.broadcast();
  
  Stream<StudySessionModel?> get sessionStream async* {
    yield _currentSession;
    yield* _sessionController.stream;
  }
  
  Stream<int> get timerStream async* {
    yield 0; // Emit initial value to prevent loading state
    yield* _timerController.stream;
  }
  
  StudySessionModel? get currentSession => _currentSession;
  bool get isPaused => _isPaused;

  /// Start a new study session
  Future<StudySessionModel> startSession({
    int? durationMinutes,
    int? breakDurationMinutes,
  }) async {
    // Check if there's already an active session
    final activeSession = await _repository.getActiveSession();
    if (activeSession != null) {
      // Auto-complete any leftover active session from previous app crash/close
      print('Found leftover active session, auto-completing it...');
      final completedSession = activeSession.copyWith(
        status: 'completed',
        endTime: DateTime.now(),
        durationMinutes: DateTime.now().difference(activeSession.startTime).inMinutes,
      );
      await _repository.updateSession(completedSession);
    }

    final session = StudySessionModel(
      startTime: DateTime.now(),
      plannedDurationMinutes: durationMinutes ?? AppConstants.defaultStudyDurationMinutes,
      breakDurationMinutes: breakDurationMinutes ?? AppConstants.defaultBreakDurationMinutes,
      status: 'active',
      createdAt: DateTime.now(),
    );

    final id = await _repository.createSession(session);
    _currentSession = session.copyWith(id: id);
    _sessionController.add(_currentSession);
    
    // Check accessibility permission on Android
    if (Platform.isAndroid) {
      final hasPermission = await _usageStatsChannel.isAccessibilityEnabled();
      if (!hasPermission) {
        throw Exception('ACCESSIBILITY_PERMISSION_REQUIRED');
      }
    }
    
    // Start countdown timer
    _startTimer(_currentSession!.plannedDurationMinutes * 60);
    
    // Start app blocking
    await _startAppBlocking();
    
    // Start app monitoring for distractions/switches
    await _startAppMonitoring();
    
    return _currentSession!;
  }

  /// Pause the current session
  Future<void> pauseSession() async {
    if (_currentSession == null) {
      throw Exception('No active session to pause');
    }

    if (_isPaused) {
      return; // Already paused, do nothing
    }

    _isPaused = true;
    
    // Note: _pausedRemainingSeconds is already being updated by _startTimer
    // We just need to cancel the timer to stop it from counting down
    
    _sessionTimer?.cancel();
    _blockingTimer?.cancel();
    _monitoringTimer?.cancel(); // Stop monitoring during pause
    
    // Stop app blocking during pause
    try {
      await _usageStatsChannel.stopAppBlocking();
    } catch (e) {
      print('Error stopping app blocking: $e');
    }
    
    print('Session paused. Remaining seconds: $_pausedRemainingSeconds');
  }

  /// Resume the paused session
  Future<void> resumeSession() async {
    if (_currentSession == null) {
      throw Exception('No session to resume');
    }

    if (!_isPaused) {
      return; // Not paused, do nothing
    }

    _isPaused = false;
    
    // Resume timer with the stored remaining time
    if (_pausedRemainingSeconds > 0) {
      _startTimer(_pausedRemainingSeconds);
    }
    
    // Resume app blocking
    try {
      await _startAppBlocking();
    } catch (e) {
      print('Error starting app blocking: $e');
    }
    
    // Resume app monitoring
    try {
      await _startAppMonitoring();
    } catch (e) {
      print('Error starting app monitoring: $e');
    }
  }

  /// Start break time
  Future<void> startBreak() async {
    if (_currentSession == null) {
      throw Exception('No active session');
    }

    _sessionTimer?.cancel();
    
    // Stop app blocking during break
    await _stopAppBlocking();
    
    _currentSession = _currentSession!.copyWith(status: 'break');
    await _repository.updateSession(_currentSession!);
    _sessionController.add(_currentSession);
    
    // Start break timer
    _startBreakTimer(_currentSession!.breakDurationMinutes * 60);
  }

  /// End break and return to study
  Future<void> endBreak() async {
    if (_currentSession == null || _currentSession!.status != 'break') {
      throw Exception('No break to end');
    }

    _breakTimer?.cancel();
    
    _currentSession = _currentSession!.copyWith(status: 'active');
    await _repository.updateSession(_currentSession!);
    _sessionController.add(_currentSession);
    
    // Resume app blocking
    await _startAppBlocking();
    
    // Resume study timer
    await resumeSession();
  }

  /// End the current session
  Future<StudySessionModel> endSession({double? focusScore}) async {
    if (_currentSession == null) {
      throw Exception('No active session to end');
    }

    _sessionTimer?.cancel();
    _breakTimer?.cancel();
    _blockingTimer?.cancel();
    _monitoringTimer?.cancel();
    
    // Stop app blocking
    await _stopAppBlocking();
    
    // Reset monitoring state
    _lastForegroundApp = null;
    
    final endTime = DateTime.now();
    final duration = endTime.difference(_currentSession!.startTime).inMinutes;
    
    // Calculate focus score using improved algorithm
    final calculatedScore = focusScore ?? FocusScoreCalculator.calculateScore(
      plannedMinutes: _currentSession!.plannedDurationMinutes,
      actualMinutes: duration,
      distractionCount: _currentSession!.distractionCount,
      appSwitchCount: _currentSession!.appSwitchCount,
    );
    
    _currentSession = _currentSession!.copyWith(
      endTime: endTime,
      durationMinutes: duration,
      status: 'completed',
      focusScore: calculatedScore,
    );
    
    await _repository.updateSession(_currentSession!);
    _sessionController.add(null);
    
    final completedSession = _currentSession!;
    _currentSession = null;
    _isPaused = false;
    
    return completedSession;
  }

  /// Cancel the current session
  Future<void> cancelSession() async {
    if (_currentSession == null) {
      throw Exception('No active session to cancel');
    }

    _sessionTimer?.cancel();
    _breakTimer?.cancel();
    _blockingTimer?.cancel();
    _monitoringTimer?.cancel();
    
    // Stop app blocking
    await _stopAppBlocking();
    
    // Reset monitoring state
    _lastForegroundApp = null;
    
    _currentSession = _currentSession!.copyWith(status: 'cancelled');
    await _repository.updateSession(_currentSession!);
    _sessionController.add(null);
    
    _currentSession = null;
    _isPaused = false;
  }

  /// Increment distraction count
  Future<void> incrementDistractionCount() async {
    if (_currentSession == null) return;
    
    _currentSession = _currentSession!.copyWith(
      distractionCount: _currentSession!.distractionCount + 1,
    );
    await _repository.updateSession(_currentSession!);
    _sessionController.add(_currentSession);
  }

  /// Increment app switch count
  Future<void> incrementAppSwitchCount() async {
    if (_currentSession == null) return;
    
    _currentSession = _currentSession!.copyWith(
      appSwitchCount: _currentSession!.appSwitchCount + 1,
    );
    await _repository.updateSession(_currentSession!);
    _sessionController.add(_currentSession);
  }

  void _startTimer(int seconds) {
    int remaining = seconds;
    _pausedRemainingSeconds = remaining; // Store initial value
    _timerController.add(remaining);
    
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      remaining--;
      _pausedRemainingSeconds = remaining; // Update on each tick
      _timerController.add(remaining);
      
      if (remaining <= 0) {
        timer.cancel();
        // Auto-start break
        startBreak();
      }
    });
  }

  void _startBreakTimer(int seconds) {
    int remaining = seconds;
    _timerController.add(remaining);
    
    _breakTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      remaining--;
      _timerController.add(remaining);
      
      if (remaining <= 0) {
        timer.cancel();
        // Notify user to return to study
        // This will be handled by notification service
      }
    });
  }

  /// Start app blocking with whitelist or blocked list
  Future<void> _startAppBlocking() async {
    try {
      // Check if we have blocked apps configured
      final blockedApps = await _blockedAppRepository.getBlockedAppPackages();

      if (blockedApps.isNotEmpty) {
        // Use blocked apps list (blacklist approach)
        await _usageStatsChannel.startAppBlockingWithBlockedList(blockedApps);
      } else {
        // Fall back to allowed apps list (whitelist approach)
        final allowedApps = await _allowedAppRepository.getAllowedAppNames();

        // SAFETY: On Windows, never call startAppBlocking with an empty whitelist.
        // Doing so would instruct the native plugin to terminate ALL user processes,
        // including this app itself. Only proceed if there's at least one allowed app
        // configured, or if we're not on Windows.
        if (Platform.isWindows && allowedApps.isEmpty) {
          print('Skipping app blocking: no blocked or allowed apps configured. '
              'Configure apps in settings to enable blocking.');
          // Don't start the periodic enforcement timer either — nothing to enforce.
          return;
        }

        await _usageStatsChannel.startAppBlocking(allowedApps);
      }

      // Start periodic enforcement (every 5 seconds)
      _blockingTimer?.cancel();
      _blockingTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
        if (_currentSession?.status == 'active' && !_isPaused) {
          // Re-enforce blocking
          final blockedApps = await _blockedAppRepository.getBlockedAppPackages();
          if (blockedApps.isNotEmpty) {
            await _usageStatsChannel.startAppBlockingWithBlockedList(blockedApps);
          } else {
            final allowedApps = await _allowedAppRepository.getAllowedAppNames();
            // On Windows, never re-enforce with an empty whitelist
            if (allowedApps.isNotEmpty || !Platform.isWindows) {
              await _usageStatsChannel.startAppBlocking(allowedApps);
            }
          }
        }
      });
    } catch (e) {
      print('Error starting app blocking: $e');
    }
  }

  /// Start monitoring foreground apps for distractions and switches
  Future<void> _startAppMonitoring() async {
    _monitoringTimer?.cancel();
    _lastForegroundApp = null;
    
    _monitoringTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (_currentSession?.status == 'active' && !_isPaused) {
        try {
          // Get current foreground app
          final appName = await _usageStatsChannel.getCurrentForegroundApp();
          
          if (appName != null && appName.isNotEmpty) {
            // Detect app switch
            if (_lastForegroundApp != null && _lastForegroundApp != appName) {
              await incrementAppSwitchCount();
              print('App switch detected: $_lastForegroundApp -> $appName');
            }
            
            // Check if it's a distraction (not in whitelist)
            final allowedApps = await _allowedAppRepository.getAllowedAppNames();
            
            bool isAllowed = false;
            if (allowedApps.isEmpty) {
              // If no whitelist configured, allow all apps
              isAllowed = true;
            } else {
              // Check if app is in whitelist (case-insensitive partial match)
              final appNameLower = appName.toLowerCase();
              isAllowed = allowedApps.any((allowed) {
                final allowedLower = allowed.toLowerCase();
                return appNameLower.contains(allowedLower) ||
                       allowedLower.contains(appNameLower);
              });
            }
            
            // Increment distraction count if switching to a non-allowed app
            if (!isAllowed && _lastForegroundApp != appName) {
              await incrementDistractionCount();
              
              // Log distraction event for behavioral analysis
              if (_currentSession?.id != null) {
                final event = DistractionEventModel(
                  sessionId: _currentSession!.id!,
                  appName: appName,
                  timestamp: DateTime.now(),
                );
                await _distractionRepository.createEvent(event);
              }
              
              print('Distraction detected: $appName (not in whitelist)');
            }
            
            _lastForegroundApp = appName;
          }
        } catch (e) {
          print('Error monitoring foreground app: $e');
        }
      }
    });
  }

  /// Stop app blocking
  Future<void> _stopAppBlocking() async {
    try {
      _blockingTimer?.cancel();
      await _usageStatsChannel.stopAppBlocking();
    } catch (e) {
      print('Error stopping app blocking: $e');
    }
  }

  void dispose() {
    _sessionTimer?.cancel();
    _breakTimer?.cancel();
    _blockingTimer?.cancel();
    _monitoringTimer?.cancel();
    _sessionController.close();
    _timerController.close();
  }
}
