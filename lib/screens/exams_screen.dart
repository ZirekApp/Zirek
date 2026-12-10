import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/exam_item.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';

class ExamsScreen extends StatelessWidget {
  const ExamsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final exams = List<ExamItem>.from(provider.exams)
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('exams_title'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showExamDialog(context, existing: null),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.tr('add_exam')),
      ),
      body: exams.isEmpty
          ? Center(child: Text(l10n.tr('no_exams')))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              itemCount: exams.length,
              itemBuilder: (context, index) {
                final exam = exams[index];
                final daysLeft = exam.dateTime.difference(DateTime.now()).inDays;
                final color = Color(exam.colorValue);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    onTap: () => _showExamDialog(context, existing: exam),
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.14),
                      child: Icon(Icons.quiz_rounded, color: color),
                    ),
                    title: Text(
                      exam.subject,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (exam.title.isNotEmpty) Text(exam.title),
                        Text(
                          [
                            DateFormat('yyyy-MM-dd HH:mm').format(exam.dateTime),
                            if (exam.room.isNotEmpty) exam.room,
                          ].join(' • '),
                        ),
                        if (exam.notes.isNotEmpty)
                          Text(
                            exam.notes,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: exam.isPast
                                ? Colors.grey.withValues(alpha: 0.2)
                                : color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            exam.isPast
                                ? l10n.tr('exam_passed')
                                : '$daysLeft ${l10n.tr('days_left')}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: exam.isPast ? Colors.grey : color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    onLongPress: () => provider.deleteExam(exam.id),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _showExamDialog(
    BuildContext context, {
    required ExamItem? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final provider = context.read<AppProvider>();
    final formKey = GlobalKey<FormState>();

    final subjectCtrl = TextEditingController(text: existing?.subject ?? '');
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final roomCtrl = TextEditingController(text: existing?.room ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var dateTime =
        existing?.dateTime ?? DateTime.now().add(const Duration(days: 3));
    var colorValue = existing?.colorValue ?? AppTheme.paletteColors.last;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? l10n.tr('add_exam') : l10n.tr('edit_exam'),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: subjectCtrl,
                    decoration:
                        InputDecoration(labelText: l10n.tr('subject_name')),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? l10n.tr('required_field')
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: titleCtrl,
                    decoration:
                        InputDecoration(labelText: l10n.tr('exam_title')),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: roomCtrl,
                    decoration:
                        InputDecoration(labelText: l10n.tr('room_hall')),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration:
                        InputDecoration(labelText: l10n.tr('description')),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.event_rounded),
                    label: Text(
                      '${l10n.tr('exam_date')}: ${DateFormat('yyyy-MM-dd HH:mm').format(dateTime)}',
                    ),
                    onPressed: () async {
                      final pickedDate = await showDatePicker(
                        context: ctx,
                        initialDate: dateTime,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (pickedDate == null || !ctx.mounted) return;
                      final pickedTime = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(dateTime),
                      );
                      setDialogState(() {
                        dateTime = DateTime(
                          pickedDate.year,
                          pickedDate.month,
                          pickedDate.day,
                          pickedTime?.hour ?? dateTime.hour,
                          pickedTime?.minute ?? dateTime.minute,
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: AppTheme.paletteColors.map((c) {
                      return GestureDetector(
                        onTap: () => setDialogState(() => colorValue = c),
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: Color(c),
                          child: c == colorValue
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 16,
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
            if (existing != null)
              TextButton(
                onPressed: () async {
                  await provider.deleteExam(existing.id);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(
                  l10n.tr('delete'),
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.tr('cancel')),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final exam = ExamItem(
                  id: existing?.id ?? '',
                  subject: subjectCtrl.text.trim(),
                  title: titleCtrl.text.trim(),
                  room: roomCtrl.text.trim(),
                  dateTime: dateTime,
                  notes: notesCtrl.text.trim(),
                  colorValue: colorValue,
                );
                await provider.addOrUpdateExam(exam);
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
