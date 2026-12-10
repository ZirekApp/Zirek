import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/app_provider.dart';
import '../services/notification_service.dart';

enum _PomodoroMode { focus, shortBreak, longBreak }

class PomodoroScreen extends StatefulWidget {
  const PomodoroScreen({super.key});

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen> {
  static const Map<_PomodoroMode, int> _durations = {
    _PomodoroMode.focus: 25 * 60,
    _PomodoroMode.shortBreak: 5 * 60,
    _PomodoroMode.longBreak: 15 * 60,
  };

  _PomodoroMode _mode = _PomodoroMode.focus;
  late int _remainingSeconds;
  Timer? _timer;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = _durations[_mode]!;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _selectMode(_PomodoroMode mode) {
    _timer?.cancel();
    setState(() {
      _mode = mode;
      _running = false;
      _remainingSeconds = _durations[mode]!;
    });
  }

  void _toggleStartPause() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }

    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _onTimerFinished();
      } else {
        setState(() => _remainingSeconds -= 1);
      }
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _remainingSeconds = _durations[_mode]!;
    });
  }

  Future<void> _onTimerFinished() async {
    setState(() {
      _running = false;
      _remainingSeconds = 0;
    });
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    if (_mode == _PomodoroMode.focus) {
      await context.read<AppProvider>().incrementPomodoro();
    }
    await NotificationService.instance.showInstant(
      title: l10n.tr('pomodoro_title'),
      body: l10n.tr('pomodoro_done'),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('pomodoro_done'))),
      );
    }
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final theme = Theme.of(context);
    final total = _durations[_mode]!;
    final progress = total == 0 ? 0.0 : 1 - (_remainingSeconds / total);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('pomodoro_title'))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SegmentedButton<_PomodoroMode>(
                segments: [
                  ButtonSegment(
                    value: _PomodoroMode.focus,
                    label: Text(l10n.tr('focus_mode')),
                  ),
                  ButtonSegment(
                    value: _PomodoroMode.shortBreak,
                    label: Text(l10n.tr('short_break')),
                  ),
                  ButtonSegment(
                    value: _PomodoroMode.longBreak,
                    label: Text(l10n.tr('long_break')),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (set) => _selectMode(set.first),
              ),
              const SizedBox(height: 36),
              SizedBox(
                width: 240,
                height: 240,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 12,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                    ),
                    Center(
                      child: Text(
                        _formatTime(_remainingSeconds),
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 36),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _toggleStartPause,
                    icon: Icon(
                      _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      _running ? l10n.tr('pause') : l10n.tr('start'),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _reset,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(l10n.tr('reset')),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: Colors.deepOrange,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${l10n.tr('sessions_completed')}: ${provider.pomodoroCount}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
