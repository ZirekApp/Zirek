import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/task_item.dart';
import '../providers/app_provider.dart';
import 'exams_screen.dart';
import 'notes_screen.dart';
import 'pomodoro_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const DashboardScreen({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final theme = Theme.of(context);
    final todayClasses = provider.todayClasses;
    final upcomingTasks = provider.upcomingTasks.take(4).toList();
    final upcomingExams = provider.upcomingExams.take(3).toList();
    final progress = provider.weeklyProgress;
    final percent = (progress * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.school_rounded,
                color: theme.colorScheme.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.tr('app_name')),
                Text(
                  l10n.tr('app_subtitle'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.tr('dark_mode'),
            icon: Icon(
              provider.isDarkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
            onPressed: () => provider.setDarkMode(!provider.isDarkMode),
          ),
          IconButton(
            tooltip: l10n.tr('settings_title'),
            icon: const Icon(Icons.settings_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Weekly Progress Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.secondary,
                ],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.tr('welcome_title'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$percent%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${l10n.tr('weekly_progress')}: ${provider.weeklyCompletedCount} ${l10n.tr('completed_of')} ${provider.weeklyTotalCount}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Quick Tools
          Text(
            l10n.tr('quick_tools'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickToolCard(
                  icon: Icons.timer_rounded,
                  label: l10n.tr('focus_mode'),
                  color: const Color(0xFFEA580C),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const PomodoroScreen(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickToolCard(
                  icon: Icons.quiz_rounded,
                  label: l10n.tr('exams_title'),
                  color: const Color(0xFFDC2626),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const ExamsScreen(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickToolCard(
                  icon: Icons.sticky_note_2_rounded,
                  label: l10n.tr('notes_title'),
                  color: const Color(0xFF0D9488),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const NotesScreen(),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Today's Classes
          _SectionHeader(
            title: l10n.tr('today_classes'),
            actionLabel: l10n.tr('view_all'),
            onAction: () => onNavigateTab(1),
          ),
          const SizedBox(height: 8),
          if (todayClasses.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.event_available_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(l10n.tr('no_classes_today'))),
                  ],
                ),
              ),
            )
          else
            ...todayClasses.map(
              (c) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Container(
                    width: 8,
                    height: 44,
                    decoration: BoxDecoration(
                      color: c.color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  title: Text(
                    c.subject,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    [
                      if (c.room.isNotEmpty) c.room,
                      if (c.teacher.isNotEmpty) c.teacher,
                    ].join(' • '),
                  ),
                  trailing: Text(
                    c.timeRangeLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: c.color,
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),

          // Upcoming Deadlines
          _SectionHeader(
            title: l10n.tr('upcoming_tasks'),
            actionLabel: l10n.tr('view_all'),
            onAction: () => onNavigateTab(2),
          ),
          const SizedBox(height: 8),
          if (upcomingTasks.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.tr('no_tasks')),
              ),
            )
          else
            ...upcomingTasks.map(
              (t) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: CheckboxListTile(
                  value: t.isCompleted,
                  onChanged: (_) => provider.toggleTaskCompleted(t.id),
                  title: Text(
                    t.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${t.subject.isNotEmpty ? '${t.subject} • ' : ''}${DateFormat('MMM d, HH:mm').format(t.dueDate)}',
                  ),
                  secondary: _PriorityDot(priority: t.priority),
                ),
              ),
            ),
          const SizedBox(height: 16),

          // Upcoming Exams
          _SectionHeader(
            title: l10n.tr('upcoming_exams'),
            actionLabel: l10n.tr('view_all'),
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const ExamsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          if (upcomingExams.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.tr('no_exams')),
              ),
            )
          else
            ...upcomingExams.map(
              (e) {
                final daysLeft = e.dateTime.difference(DateTime.now()).inDays;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Color(e.colorValue).withValues(alpha: 0.15),
                      child: Icon(Icons.quiz_rounded, color: Color(e.colorValue)),
                    ),
                    title: Text(
                      e.subject,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${e.title} • ${DateFormat('MMM d, HH:mm').format(e.dateTime)}',
                    ),
                    trailing: Chip(
                      label: Text('$daysLeft ${l10n.tr('days_left')}'),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}

class _QuickToolCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickToolCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.14),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriorityDot extends StatelessWidget {
  final TaskPriority priority;
  const _PriorityDot({required this.priority});

  @override
  Widget build(BuildContext context) {
    final color = switch (priority) {
      TaskPriority.high => Colors.red,
      TaskPriority.medium => Colors.orange,
      TaskPriority.low => Colors.green,
    };
    return Icon(Icons.flag_rounded, color: color);
  }
}
