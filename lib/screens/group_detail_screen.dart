import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import '../models/class_group.dart';
import '../models/task_item.dart';
import '../providers/app_provider.dart';
import '../services/cloudinary_service.dart';
import '../services/firebase_group_service.dart';

class GroupDetailScreen extends StatefulWidget {
  final ClassGroup group;

  const GroupDetailScreen({super.key, required this.group});

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _msgCtrl = TextEditingController();
  final _picker = ImagePicker();
  final _cloudinary = CloudinaryService();
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fb = FirebaseGroupService.instance;
    final isAdmin = widget.group.isAdmin(fb.currentUser?.uid);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.group.name),
            Text(
              '${l10n.tr('invite_code')}: ${widget.group.inviteCode}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.tr('copy_code'),
            icon: const Icon(Icons.copy_rounded),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: widget.group.inviteCode));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.tr('code_copied'))),
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: const Icon(Icons.chat_rounded), text: l10n.tr('chat_tab')),
            Tab(
              icon: const Icon(Icons.assignment_rounded),
              text: l10n.tr('assignments_tab'),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildChatTab(context, l10n),
          _buildAssignmentsTab(context, l10n, isAdmin),
        ],
      ),
    );
  }

  Widget _buildChatTab(BuildContext context, AppLocalizations l10n) {
    final fb = FirebaseGroupService.instance;
    final myUid = fb.currentUser?.uid;

    return Column(
      children: [
        Expanded(
          child: StreamBuilder<List<ChatMessage>>(
            stream: fb.watchMessages(widget.group.id),
            builder: (context, snap) {
              final messages = snap.data ?? const [];
              return ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final m = messages[index];
                  final isMe = m.senderId == myUid;
                  return Align(
                    alignment: isMe
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.centerStart,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      constraints: const BoxConstraints(maxWidth: 320),
                      decoration: BoxDecoration(
                        color: isMe
                            ? Theme.of(context).colorScheme.primaryContainer
                            : Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.senderName,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          if (m.type == ChatMessageType.image &&
                              m.mediaUrl != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                m.mediaUrl!,
                                height: 180,
                                fit: BoxFit.cover,
                              ),
                            ),
                          if (m.type == ChatMessageType.video &&
                              m.mediaUrl != null)
                            OutlinedButton.icon(
                              icon: const Icon(Icons.play_circle_fill_rounded),
                              label: Text(l10n.tr('open_video')),
                              onPressed: () => launchUrl(
                                Uri.parse(m.mediaUrl!),
                                mode: LaunchMode.externalApplication,
                              ),
                            ),
                          if (m.text.isNotEmpty) Text(m.text),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('HH:mm').format(m.createdAt),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (_uploading)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Text(l10n.tr('uploading')),
              ],
            ),
          ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                IconButton(
                  tooltip: l10n.tr('send_image'),
                  icon: const Icon(Icons.image_rounded),
                  onPressed: _uploading
                      ? null
                      : () => _pickAndUploadMedia(context, isVideo: false),
                ),
                IconButton(
                  tooltip: l10n.tr('send_video'),
                  icon: const Icon(Icons.videocam_rounded),
                  onPressed: _uploading
                      ? null
                      : () => _pickAndUploadMedia(context, isVideo: true),
                ),
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    decoration: InputDecoration(
                      hintText: l10n.tr('type_message'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    onSubmitted: (_) => _sendText(),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  icon: const Icon(Icons.send_rounded),
                  onPressed: _sendText,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAssignmentsTab(
    BuildContext context,
    AppLocalizations l10n,
    bool isAdmin,
  ) {
    final fb = FirebaseGroupService.instance;

    return Scaffold(
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _showPublishAssignmentDialog(context),
              icon: const Icon(Icons.campaign_rounded),
              label: Text(l10n.tr('publish_assignment')),
            )
          : null,
      body: StreamBuilder<List<TaskItem>>(
        stream: fb.watchGroupAssignments(widget.group),
        builder: (context, snap) {
          final items = snap.data ?? const [];
          if (items.isEmpty) {
            return Center(child: Text(l10n.tr('no_tasks')));
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final t = items[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(Icons.assignment_turned_in_rounded),
                  title: Text(
                    t.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${t.subject.isNotEmpty ? '${t.subject} • ' : ''}${DateFormat('yyyy-MM-dd HH:mm').format(t.dueDate)}',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _sendText() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();
    await FirebaseGroupService.instance.sendMessage(
      groupId: widget.group.id,
      text: text,
    );
  }

  Future<void> _pickAndUploadMedia(
    BuildContext context, {
    required bool isVideo,
  }) async {
    final l10n = AppLocalizations.of(context);
    final provider = context.read<AppProvider>();

    if (provider.cloudinaryCloudName.isEmpty ||
        provider.cloudinaryUploadPreset.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('cloudinary_not_configured'))),
      );
      return;
    }

    final file = isVideo
        ? await _picker.pickVideo(source: ImageSource.gallery)
        : await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    final size = await file.length();
    if (!CloudinaryService.isSizeValid(bytes: size, isVideo: isVideo)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isVideo
                  ? l10n.tr('file_too_large_video')
                  : l10n.tr('file_too_large_image'),
            ),
          ),
        );
      }
      return;
    }

    setState(() => _uploading = true);
    try {
      final result = await _cloudinary.uploadUnsigned(
        file: file,
        isVideo: isVideo,
        cloudName: provider.cloudinaryCloudName,
        uploadPreset: provider.cloudinaryUploadPreset,
      );
      await FirebaseGroupService.instance.sendMessage(
        groupId: widget.group.id,
        text: '',
        type: isVideo ? ChatMessageType.video : ChatMessageType.image,
        mediaUrl: result.secureUrl,
        mediaSizeBytes: result.bytes,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _showPublishAssignmentDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final titleCtrl = TextEditingController();
    final subjectCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var priority = TaskPriority.high;
    var dueDate = DateTime.now().add(const Duration(days: 2));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.tr('publish_assignment')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(labelText: l10n.tr('task_title')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subjectCtrl,
                  decoration:
                      InputDecoration(labelText: l10n.tr('subject_name')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration:
                      InputDecoration(labelText: l10n.tr('description')),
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
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event_rounded),
                  label: Text(DateFormat('yyyy-MM-dd HH:mm').format(dueDate)),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: dueDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (d == null || !ctx.mounted) return;
                    final t = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay.fromDateTime(dueDate),
                    );
                    setDialogState(() {
                      dueDate = DateTime(
                        d.year,
                        d.month,
                        d.day,
                        t?.hour ?? dueDate.hour,
                        t?.minute ?? dueDate.minute,
                      );
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.tr('cancel')),
            ),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await FirebaseGroupService.instance.publishGroupAssignment(
                  group: widget.group,
                  title: titleCtrl.text,
                  subject: subjectCtrl.text,
                  description: descCtrl.text,
                  dueDate: dueDate,
                  priority: priority,
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.tr('assignment_published'))),
                  );
                }
              },
              child: Text(l10n.tr('save')),
            ),
          ],
        ),
      ),
    );
  }
}
