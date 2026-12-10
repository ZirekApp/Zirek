import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/class_session.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  // Ordered Saturday -> Friday (ISO: 6, 7, 1, 2, 3, 4, 5)
  static const List<int> _weekDays = [6, 7, 1, 2, 3, 4, 5];

  late int _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now().weekday;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final sessions = provider.classesForDay(_selectedDay);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('timetable_title'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showClassDialog(context, existing: null),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.tr('add_class')),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 58,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _weekDays.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final day = _weekDays[index];
                final selected = day == _selectedDay;
                final count = provider.classesForDay(day).length;
                return ChoiceChip(
                  selected: selected,
                  label: Text(
                    count > 0
                        ? '${l10n.dayName(day)} ($count)'
                        : l10n.dayName(day),
                  ),
                  onSelected: (_) => setState(() => _selectedDay = day),
                );
              },
            ),
          ),
          Expanded(
            child: sessions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 56,
                          color: theme.colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        Text(l10n.tr('no_classes_day')),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: sessions.length,
                    itemBuilder: (context, index) {
                      final session = sessions[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () =>
                              _showClassDialog(context, existing: session),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    color: session.color,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        session.subject,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      if (session.room.isNotEmpty)
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.meeting_room_outlined,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(session.room),
                                          ],
                                        ),
                                      if (session.teacher.isNotEmpty)
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.person_outline_rounded,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(session.teacher),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: session.color
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        session.timeRangeLabel,
                                        style: TextStyle(
                                          color: session.color,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                      ),
                                      onPressed: () =>
                                          provider.deleteClass(session.id),
                                    ),
                                  ],
                                ),
                              ],
                            ),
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

  Future<void> _showClassDialog(
    BuildContext context, {
    required ClassSession? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final provider = context.read<AppProvider>();
    final formKey = GlobalKey<FormState>();

    final subjectCtrl = TextEditingController(text: existing?.subject ?? '');
    final roomCtrl = TextEditingController(text: existing?.room ?? '');
    final teacherCtrl = TextEditingController(text: existing?.teacher ?? '');

    var day = existing?.dayOfWeek ?? _selectedDay;
    var startTime = existing?.startTime ?? const TimeOfDay(hour: 8, minute: 30);
    var endTime = existing?.endTime ?? const TimeOfDay(hour: 10, minute: 0);
    var colorValue = existing?.colorValue ?? AppTheme.paletteColors.first;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? l10n.tr('add_class') : l10n.tr('edit_class'),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: subjectCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.tr('subject_name'),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? l10n.tr('required_field')
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: roomCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.tr('room_hall'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: teacherCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.tr('teacher_name'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    initialValue: day,
                    decoration: InputDecoration(
                      labelText: l10n.tr('day_of_week'),
                    ),
                    items: _weekDays
                        .map(
                          (d) => DropdownMenuItem<int>(
                            value: d,
                            child: Text(l10n.dayName(d)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => day = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.access_time_rounded, size: 18),
                          label: Text(
                            '${l10n.tr('start_time')}\n${startTime.format(ctx)}',
                            textAlign: TextAlign.center,
                          ),
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: startTime,
                            );
                            if (picked != null) {
                              setDialogState(() => startTime = picked);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.access_time_rounded, size: 18),
                          label: Text(
                            '${l10n.tr('end_time')}\n${endTime.format(ctx)}',
                            textAlign: TextAlign.center,
                          ),
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: endTime,
                            );
                            if (picked != null) {
                              setDialogState(() => endTime = picked);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(l10n.tr('color')),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppTheme.paletteColors.map((c) {
                      final active = c == colorValue;
                      return GestureDetector(
                        onTap: () => setDialogState(() => colorValue = c),
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Color(c),
                          child: active
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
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
                final startMin = startTime.hour * 60 + startTime.minute;
                final endMin = endTime.hour * 60 + endTime.minute;
                final session = ClassSession(
                  id: existing?.id ?? '',
                  subject: subjectCtrl.text.trim(),
                  room: roomCtrl.text.trim(),
                  teacher: teacherCtrl.text.trim(),
                  dayOfWeek: day,
                  startMinutes: startMin,
                  endMinutes: endMin > startMin ? endMin : startMin + 45,
                  colorValue: colorValue,
                );
                await provider.addOrUpdateClass(session);
                if (ctx.mounted) Navigator.pop(ctx);
                setState(() => _selectedDay = day);
              },
              child: Text(l10n.tr('save')),
            ),
          ],
        ),
      ),
    );
  }
}
