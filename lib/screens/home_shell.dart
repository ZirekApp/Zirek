import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import 'dashboard_screen.dart';
import 'exams_screen.dart';
import 'groups_screen.dart';
import 'notes_screen.dart';
import 'pomodoro_screen.dart';
import 'settings_screen.dart';
import 'tasks_screen.dart';
import 'timetable_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isWide = MediaQuery.of(context).size.width >= 820;

    final pages = [
      DashboardScreen(onNavigateTab: (i) => setState(() => _index = i)),
      const TimetableScreen(),
      const TasksScreen(),
      const GroupsScreen(),
      const _MoreHubScreen(),
    ];

    final destinations = [
      NavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: const Icon(Icons.home_rounded),
        label: l10n.tr('nav_home'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.calendar_view_week_outlined),
        selectedIcon: const Icon(Icons.calendar_view_week_rounded),
        label: l10n.tr('nav_timetable'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.task_alt_outlined),
        selectedIcon: const Icon(Icons.task_alt_rounded),
        label: l10n.tr('nav_tasks'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.groups_outlined),
        selectedIcon: const Icon(Icons.groups_rounded),
        label: l10n.tr('nav_groups'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.grid_view_outlined),
        selectedIcon: const Icon(Icons.grid_view_rounded),
        label: l10n.tr('nav_more'),
      ),
    ];

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              labelType: NavigationRailLabelType.all,
              destinations: [
                NavigationRailDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: Text(l10n.tr('nav_home')),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.calendar_view_week_outlined),
                  selectedIcon: const Icon(Icons.calendar_view_week_rounded),
                  label: Text(l10n.tr('nav_timetable')),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.task_alt_outlined),
                  selectedIcon: const Icon(Icons.task_alt_rounded),
                  label: Text(l10n.tr('nav_tasks')),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.groups_outlined),
                  selectedIcon: const Icon(Icons.groups_rounded),
                  label: Text(l10n.tr('nav_groups')),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.grid_view_outlined),
                  selectedIcon: const Icon(Icons.grid_view_rounded),
                  label: Text(l10n.tr('nav_more')),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: IndexedStack(index: _index, children: pages)),
          ],
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: destinations,
      ),
    );
  }
}

class _MoreHubScreen extends StatelessWidget {
  const _MoreHubScreen();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('nav_more'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HubTile(
            icon: Icons.quiz_rounded,
            color: const Color(0xFFDC2626),
            title: l10n.tr('exams_title'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const ExamsScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _HubTile(
            icon: Icons.sticky_note_2_rounded,
            color: const Color(0xFF0D9488),
            title: l10n.tr('notes_title'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const NotesScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _HubTile(
            icon: Icons.timer_rounded,
            color: const Color(0xFFEA580C),
            title: l10n.tr('pomodoro_title'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const PomodoroScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _HubTile(
            icon: Icons.settings_rounded,
            color: const Color(0xFF4F46E5),
            title: l10n.tr('settings_title'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;

  const _HubTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
