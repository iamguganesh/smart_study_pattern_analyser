import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/study_providers.dart';
import '../../data/models/study_session_model.dart';
import '../../data/models/blocked_app_model.dart';
import '../../data/repositories/blocked_app_repository.dart';

// ─── Common distracting apps to show in the quick-picker ───────────────────
const _kCommonApps = [
  _AppEntry('chrome',   'Chrome',   Icons.language,        Colors.green),
  _AppEntry('msedge',   'Edge',     Icons.web,             Colors.blue),
  _AppEntry('firefox',  'Firefox',  Icons.local_fire_department, Colors.orange),
  _AppEntry('discord',  'Discord',  Icons.headset_mic,     Color(0xFF5865F2)),
  _AppEntry('spotify',  'Spotify',  Icons.music_note,      Color(0xFF1DB954)),
  _AppEntry('steam',    'Steam',    Icons.sports_esports,  Color(0xFF1B2838)),
  _AppEntry('whatsapp', 'WhatsApp', Icons.chat,            Color(0xFF25D366)),
  _AppEntry('telegram', 'Telegram', Icons.send,            Color(0xFF0088CC)),
  _AppEntry('Slack',    'Slack',    Icons.workspaces,      Color(0xFF4A154B)),
  _AppEntry('YouTube',  'YouTube',  Icons.play_circle,     Colors.red),
  _AppEntry('netflix',  'Netflix',  Icons.tv,              Colors.red),
  _AppEntry('vlc',      'VLC',      Icons.movie,           Colors.orange),
];

class _AppEntry {
  final String id;
  final String label;
  final IconData icon;
  final Color color;
  const _AppEntry(this.id, this.label, this.icon, this.color);
}

// ─── Screen ────────────────────────────────────────────────────────────────
class StudySessionScreen extends ConsumerStatefulWidget {
  const StudySessionScreen({super.key});

  @override
  ConsumerState<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends ConsumerState<StudySessionScreen>
    with SingleTickerProviderStateMixin {
  int _selectedDuration = 50;
  final Set<String> _appsToBlock = {};
  final BlockedAppRepository _blockedRepo = BlockedAppRepository();

  late AnimationController _shieldController;
  late Animation<double> _shieldPulse;

  @override
  void initState() {
    super.initState();
    _shieldController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _shieldPulse = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _shieldController, curve: Curves.easeInOut),
    );

    _loadExistingBlockedApps();
  }

  @override
  void dispose() {
    _shieldController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingBlockedApps() async {
    try {
      final existing = await _blockedRepo.getBlockedAppPackages();
      setState(() {
        for (final pkg in existing) {
          _appsToBlock.add(pkg);
        }
      });
    } catch (_) {}
  }

  // ── Save selected apps to DB then start session ──────────────────────────
  Future<void> _startSession(WidgetRef ref) async {
    try {
      // Persist the blocking list
      await _blockedRepo.clearAllBlockedApps();
      for (final id in _appsToBlock) {
        final entry = _kCommonApps.firstWhere((a) => a.id == id,
            orElse: () => _AppEntry(id, id, Icons.app_blocking, Colors.grey));
        await _blockedRepo.createBlockedApp(BlockedAppModel(
          appName: entry.label,
          packageName: entry.id,
          isBlocked: true,
        ));
      }

      final manager = ref.read(studySessionManagerProvider);
      await manager.startSession(durationMinutes: _selectedDuration);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _pauseSession(WidgetRef ref) async {
    try {
      final manager = ref.read(studySessionManagerProvider);
      if (manager.isPaused) {
        await manager.resumeSession();
      } else {
        await manager.pauseSession();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _endSession(WidgetRef ref) async {
    try {
      final manager = ref.read(studySessionManagerProvider);
      await manager.endSession();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _endBreak(WidgetRef ref) async {
    try {
      final manager = ref.read(studySessionManagerProvider);
      await manager.endBreak();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final sessionAsync = ref.watch(studySessionStreamProvider);
    final timerAsync = ref.watch(timerStreamProvider);

    return sessionAsync.when(
      data: (session) {
        final isActive = session != null && session.status == 'active';
        final isBreak = session?.status == 'break';

        return Scaffold(
          appBar: AppBar(
            title: const Text('Study Session'),
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // ── Timer circle ─────────────────────────────────────────
                _TimerCircle(
                  timerAsync: timerAsync,
                  isBreak: isBreak,
                  isActive: isActive,
                ),
                const SizedBox(height: 20),

                // ── Stats row (only when session running) ─────────────────
                if (isActive || isBreak)
                  _StatsRow(
                    distractions: session?.distractionCount ?? 0,
                    switches: session?.appSwitchCount ?? 0,
                  ),

                const SizedBox(height: 20),

                // ── BLOCKING STATUS PANEL (shown while active/break) ──────
                if ((isActive || isBreak) && _appsToBlock.isNotEmpty)
                  _BlockingStatusPanel(
                    blockedAppIds: _appsToBlock,
                    pulse: _shieldPulse,
                    isPaused: ref.watch(studySessionManagerProvider).isPaused,
                  ),

                // ── PRE-SESSION: App picker + duration + start button ─────
                if (!isActive && !isBreak) ...[
                  _AppBlockPicker(
                    selectedApps: _appsToBlock,
                    onToggle: (id) {
                      setState(() {
                        if (_appsToBlock.contains(id)) {
                          _appsToBlock.remove(id);
                        } else {
                          _appsToBlock.add(id);
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  _DurationSelector(
                    value: _selectedDuration,
                    onChange: (v) => setState(() => _selectedDuration = v),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () => _startSession(ref),
                      icon: const Icon(Icons.play_arrow_rounded, size: 28),
                      label: Text(
                        _appsToBlock.isEmpty
                            ? 'Start Session'
                            : 'Start + Block ${_appsToBlock.length} App${_appsToBlock.length > 1 ? "s" : ""}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  if (!Platform.isAndroid && !Platform.isIOS)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Selected apps will be terminated during the session.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],

                // ── Active session controls ───────────────────────────────
                if (isActive) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _pauseSession(ref),
                          icon: Icon(
                            ref.watch(studySessionManagerProvider).isPaused
                                ? Icons.play_arrow
                                : Icons.pause,
                          ),
                          label: Text(
                            ref.watch(studySessionManagerProvider).isPaused
                                ? 'Resume'
                                : 'Pause',
                          ),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _endSession(ref),
                          icon: const Icon(Icons.stop),
                          label: const Text('End'),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                // ── Break controls ────────────────────────────────────────
                if (isBreak) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () => _endBreak(ref),
                      icon: const Icon(Icons.school),
                      label: const Text('Resume Studying',
                          style: TextStyle(fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        body: Center(child: Text('Error: $error')),
      ),
    );
  }
}

// ─── Timer display circle ───────────────────────────────────────────────────
class _TimerCircle extends StatelessWidget {
  final AsyncValue<int> timerAsync;
  final bool isBreak;
  final bool isActive;

  const _TimerCircle({
    required this.timerAsync,
    required this.isBreak,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    final color = isBreak ? Colors.green : Colors.indigo;

    return Column(
      children: [
        Text(
          isBreak ? '☕ Break Time' : isActive ? '📚 Study Time' : '🎯 Ready to Focus?',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        const SizedBox(height: 16),
        Container(
          width: 220,
          height: 220,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isBreak
                  ? [Colors.green.shade300, Colors.green.shade700]
                  : [Colors.indigo.shade300, Colors.indigo.shade700],
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Center(
            child: timerAsync.when(
              data: (secs) {
                final m = secs ~/ 60;
                final s = secs % 60;
                return Text(
                  '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    fontSize: 52,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 2,
                  ),
                );
              },
              loading: () => const Text('--:--',
                  style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
              error: (_, __) => const Text('Error',
                  style: TextStyle(color: Colors.white)),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Stats chips row ────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final int distractions;
  final int switches;
  const _StatsRow({required this.distractions, required this.switches});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _StatChip(
          icon: Icons.warning_amber_rounded,
          label: 'Distractions',
          value: '$distractions',
          color: Colors.orange,
        ),
        const SizedBox(width: 16),
        _StatChip(
          icon: Icons.swap_horiz,
          label: 'App Switches',
          value: '$switches',
          color: Colors.purple,
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _StatChip(
      {required this.icon,
      required this.label,
      required this.value,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color)),
              Text(label,
                  style: TextStyle(
                      fontSize: 11, color: color.withOpacity(0.8))),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Blocking status panel (shown while session is active) ──────────────────
class _BlockingStatusPanel extends StatelessWidget {
  final Set<String> blockedAppIds;
  final Animation<double> pulse;
  final bool isPaused;

  const _BlockingStatusPanel({
    required this.blockedAppIds,
    required this.pulse,
    required this.isPaused,
  });

  @override
  Widget build(BuildContext context) {
    final blockedEntries = _kCommonApps.where((a) => blockedAppIds.contains(a.id)).toList();
    // Also include any custom IDs not in the preset list
    final customIds = blockedAppIds
        .where((id) => !_kCommonApps.any((a) => a.id == id))
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPaused
              ? [Colors.grey.shade100, Colors.grey.shade200]
              : [Colors.red.shade50, Colors.orange.shade50],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPaused
              ? Colors.grey.shade300
              : Colors.red.shade200,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (isPaused ? Colors.grey : Colors.red).withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              ScaleTransition(
                scale: isPaused ? const AlwaysStoppedAnimation(1.0) : pulse,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isPaused
                        ? Colors.grey.shade300
                        : Colors.red.shade100,
                  ),
                  child: Icon(
                    Icons.shield,
                    color: isPaused ? Colors.grey : Colors.red.shade700,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPaused ? 'Blocking Paused' : '🔴 Blocking Active',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color:
                            isPaused ? Colors.grey.shade700 : Colors.red.shade800,
                      ),
                    ),
                    Text(
                      isPaused
                          ? '${blockedAppIds.length} apps ready to block on resume'
                          : '${blockedAppIds.length} app${blockedAppIds.length > 1 ? "s" : ""} terminated during this session',
                      style: TextStyle(
                        fontSize: 12,
                        color: isPaused
                            ? Colors.grey.shade500
                            : Colors.red.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // App chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...blockedEntries.map((a) => _BlockedAppChip(
                    icon: a.icon,
                    label: a.label,
                    color: a.color,
                    isPaused: isPaused,
                  )),
              ...customIds.map((id) => _BlockedAppChip(
                    icon: Icons.app_blocking,
                    label: id,
                    color: Colors.grey,
                    isPaused: isPaused,
                  )),
            ],
          ),
        ],
      ),
    );
  }
}

class _BlockedAppChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isPaused;
  const _BlockedAppChip(
      {required this.icon,
      required this.label,
      required this.color,
      required this.isPaused});

  @override
  Widget build(BuildContext context) {
    final effectiveColor = isPaused ? Colors.grey : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: effectiveColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: effectiveColor.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.block, size: 13, color: isPaused ? Colors.grey : Colors.red),
          const SizedBox(width: 4),
          Icon(icon, size: 16, color: effectiveColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: effectiveColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Pre-session app selector ───────────────────────────────────────────────
class _AppBlockPicker extends StatelessWidget {
  final Set<String> selectedApps;
  final ValueChanged<String> onToggle;
  const _AppBlockPicker(
      {required this.selectedApps, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.indigo.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.indigo.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.block, color: Colors.indigo.shade600, size: 20),
              const SizedBox(width: 8),
              Text(
                'Block Distracting Apps',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.indigo.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Tap apps to block them during your session.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _kCommonApps.map((app) {
              final selected = selectedApps.contains(app.id);
              return GestureDetector(
                onTap: () => onToggle(app.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? app.color.withOpacity(0.15)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected
                          ? app.color.withOpacity(0.7)
                          : Colors.grey.shade300,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        app.icon,
                        size: 18,
                        color: selected ? app.color : Colors.grey,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        app.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: selected ? app.color : Colors.grey.shade700,
                        ),
                      ),
                      if (selected) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.check_circle,
                            size: 14, color: app.color),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          if (selectedApps.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                '${selectedApps.length} app${selectedApps.length > 1 ? "s" : ""} will be blocked',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.red.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Duration selector ──────────────────────────────────────────────────────
class _DurationSelector extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChange;
  const _DurationSelector({required this.value, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Session duration:',
          style: TextStyle(
              fontWeight: FontWeight.w600, color: Colors.grey.shade700),
        ),
        const SizedBox(width: 12),
        DropdownButton<int>(
          value: value,
          borderRadius: BorderRadius.circular(12),
          underline: const SizedBox(),
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 15, color: Colors.indigo),
          items: [25, 50, 90].map((m) {
            return DropdownMenuItem(
              value: m,
              child: Text('$m min'),
            );
          }).toList(),
          onChanged: (v) {
            if (v != null) onChange(v);
          },
        ),
      ],
    );
  }
}
