import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/task_item.dart';
import '../providers/app_provider.dart';

enum _TaskFilter { all, pending, completed, group }

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  _TaskFilter _filter = _TaskFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final theme = Theme.of(context);

    final filtered = provider.tasks.where((t) {
      return switch (_filter) {
        _TaskFilter.all => true,
        _TaskFilter.pending => !t.isCompleted,
        _TaskFilter.completed => t.isCompleted,
        _TaskFilter.group => t.isFromGroup,
      };
    }).toList()
      ..sort((a, b) {
        if (a.isCompleted != b.isCompleted) {
          return a.isCompleted ? 1 : -1;
        }
        return a.dueDate.compareTo(b.dueDate);
      });

    final progress = provider.weeklyProgress;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('tasks_title'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTaskDialog(context, existing: null),
        icon: const Icon(Icons.add_task_rounded),
        label: Text(l10n.tr('add_task')),
      ),
      body: Column(
        children: [
          // Weekly Progress Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.tr('weekly_progress'),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${provider.weeklyCompletedCount}/${provider.weeklyTotalCount} (${(progress * 100).round()}%)',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Filter Chips
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildChip(l10n.tr('filter_all'), _TaskFilter.all),
                const SizedBox(width: 8),
                _buildChip(l10n.tr('filter_pending'), _TaskFilter.pending),
                const SizedBox(width: 8),
                _buildChip(l10n.tr('filter_completed'), _TaskFilter.completed),
                const SizedBox(width: 8),
                _buildChip(l10n.tr('filter_group'), _TaskFilter.group),
              ],
            ),
          ),
          const SizedBox(height: 6),

          Expanded(
            child: filtered.isEmpty
                ? Center(child: Text(l10n.tr('no_tasks')))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final task = filtered[index];
                      final priorityColor = switch (task.priority) {
                        TaskPriority.high => Colors.red,
                        TaskPriority.medium => Colors.orange,
                        TaskPriority.low => Colors.green,
                      };
                      final priorityLabel = switch (task.priority) {
                        TaskPriority.high => l10n.tr('priority_high'),
                        TaskPriority.medium => l10n.tr('priority_medium'),
                        TaskPriority.low => l10n.tr('priority_low'),
                      };

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          onTap: () => _showTaskDialog(context, existing: task),
                          leading: Checkbox(
                            value: task.isCompleted,
                            onChanged: (_) =>
                                provider.toggleTaskCompleted(task.id),
                          ),
                          title: Text(
                            task.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (task.subject.isNotEmpty) Text(task.subject),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _SmallBadge(
                                    label: DateFormat('MMM d, HH:mm')
                                        .format(task.dueDate),
                                    color: task.isOverdue
                                        ? Colors.red
                                        : theme.colorScheme.primary,
                                  ),
                                  _SmallBadge(
                                    label: priorityLabel,
                                    color: priorityColor,
                                  ),
                                  if (task.isFromGroup)
                                    _SmallBadge(
                                      label: task.groupName ??
                                          l10n.tr('from_group'),
                                      color: Colors.teal,
                                    ),
                                  if (task.isOverdue)
                                    _SmallBadge(
                                      label: l10n.tr('overdue'),
                                      color: Colors.red,
                                    ),
                                ],
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => provider.deleteTask(task.id),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, _TaskFilter value) {
    return ChoiceChip(
      selected: _filter == value,
      label: Text(label),
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Future<void> _showTaskDialog(
    BuildContext context, {
    required TaskItem? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final provider = context.read<AppProvider>();
    final formKey = GlobalKey<FormState>();

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subjectCtrl = TextEditingController(text: existing?.subject ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    var priority = existing?.priority ?? TaskPriority.medium;
    var dueDate =
        existing?.dueDate ?? DateTime.now().add(const Duration(days: 1));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? l10n.tr('add_task') : l10n.tr('edit_task'),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.tr('task_title'),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? l10n.tr('required_field')
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: subjectCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.tr('subject_name'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: l10n.tr('description'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<TaskPriority>(
                    initialValue: priority,
                    decoration: InputDecoration(labelText: l10n.tr('priority')),
                    items: [
                      DropdownMenuItem(
                        value: TaskPriority.high,
                        child: Text(l10n.tr('priority_high')),
                      ),
                      DropdownMenuItem(
                        value: TaskPriority.medium,
                        child: Text(l10n.tr('priority_medium')),
                      ),
                      DropdownMenuItem(
                        value: TaskPriority.low,
                        child: Text(l10n.tr('priority_low')),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => priority = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.event_rounded),
                    label: Text(
                      '${l10n.tr('due_date')}: ${DateFormat('yyyy-MM-dd HH:mm').format(dueDate)}',
                    ),
                    onPressed: () async {
                      final pickedDate = await showDatePicker(
                        context: ctx,
                        initialDate: dueDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (pickedDate == null || !ctx.mounted) return;
                      final pickedTime = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(dueDate),
                      );
                      setDialogState(() {
                        dueDate = DateTime(
                          pickedDate.year,
                          pickedDate.month,
                          pickedDate.day,
                          pickedTime?.hour ?? dueDate.hour,
                          pickedTime?.minute ?? dueDate.minute,
                        );
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.tr('cancel')),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final task = TaskItem(
                  id: existing?.id ?? '',
                  title: titleCtrl.text.trim(),
                  subject: subjectCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  dueDate: dueDate,
                  priority: priority,
                  isCompleted: existing?.isCompleted ?? false,
                  groupId: existing?.groupId,
                  groupName: existing?.groupName,
                  createdAt: existing?.createdAt ?? DateTime.now(),
                );
                await provider.addOrUpdateTask(task);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(l10n.tr('save')),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _SmallBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
