import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/usecases/study_session_manager.dart';
import '../../data/models/study_session_model.dart';

/// Provider for the StudySessionManager instance
final studySessionManagerProvider = Provider<StudySessionManager>((ref) {
  final manager = StudySessionManager();
  ref.onDispose(() => manager.dispose());
  return manager;
});

/// Stream provider for current session updates
final studySessionStreamProvider = StreamProvider<StudySessionModel?>((ref) {
  final manager = ref.watch(studySessionManagerProvider);
  return manager.sessionStream;
});

/// Stream provider for timer updates
final timerStreamProvider = StreamProvider<int>((ref) {
  final manager = ref.watch(studySessionManagerProvider);
  return manager.timerStream;
});
