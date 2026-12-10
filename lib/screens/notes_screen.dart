import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/note_item.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filtered = provider.notes.where((n) {
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return n.title.toLowerCase().contains(q) ||
          n.content.toLowerCase().contains(q) ||
          n.subject.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('notes_title'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showNoteDialog(context, existing: null),
        icon: const Icon(Icons.note_add_rounded),
        label: Text(l10n.tr('add_note')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: l10n.tr('search_notes'),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Text(l10n.tr('no_notes')))
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 260,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.92,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final note = filtered[index];
                      final bg = isDark
                          ? Color(note.colorValue).withValues(alpha: 0.18)
                          : Color(note.colorValue);

                      return Card(
                        color: bg,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _showNoteDialog(context, existing: note),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (note.subject.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    margin: const EdgeInsets.only(bottom: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      note.subject,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                Text(
                                  note.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 6),
                                Expanded(
                                  child: Text(
                                    note.content,
                                    overflow: TextOverflow.fade,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  DateFormat('MMM d').format(note.updatedAt),
                                  style: Theme.of(context).textTheme.labelSmall,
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

  Future<void> _showNoteDialog(
    BuildContext context, {
    required NoteItem? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final provider = context.read<AppProvider>();
    final formKey = GlobalKey<FormState>();

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subjectCtrl = TextEditingController(text: existing?.subject ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    var colorValue = existing?.colorValue ?? AppTheme.noteColors.first;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? l10n.tr('add_note') : l10n.tr('edit_note'),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: InputDecoration(labelText: l10n.tr('note_title')),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? l10n.tr('required_field')
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: subjectCtrl,
                    decoration:
                        InputDecoration(labelText: l10n.tr('subject_name')),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: contentCtrl,
                    maxLines: 5,
                    decoration:
                        InputDecoration(labelText: l10n.tr('note_content')),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: AppTheme.noteColors.map((c) {
                      return GestureDetector(
                        onTap: () => setDialogState(() => colorValue = c),
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: Color(c),
                          child: c == colorValue
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.black87,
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
                  await provider.deleteNote(existing.id);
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
                final note = NoteItem(
                  id: existing?.id ?? '',
                  title: titleCtrl.text.trim(),
                  subject: subjectCtrl.text.trim(),
                  content: contentCtrl.text.trim(),
                  colorValue: colorValue,
                  updatedAt: DateTime.now(),
                );
                await provider.addOrUpdateNote(note);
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
