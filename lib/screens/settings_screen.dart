import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/app_provider.dart';
import '../services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _cloudNameCtrl;
  late TextEditingController _presetCtrl;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    _cloudNameCtrl = TextEditingController(text: provider.cloudinaryCloudName);
    _presetCtrl = TextEditingController(text: provider.cloudinaryUploadPreset);
  }

  @override
  void dispose() {
    _cloudNameCtrl.dispose();
    _presetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('settings_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Language
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('language'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('کوردی (سۆرانی)'),
                        selected: provider.locale.languageCode == 'ckb',
                        onSelected: (_) => provider.setLocale('ckb'),
                      ),
                      ChoiceChip(
                        label: const Text('العربية'),
                        selected: provider.locale.languageCode == 'ar',
                        onSelected: (_) => provider.setLocale('ar'),
                      ),
                      ChoiceChip(
                        label: const Text('English'),
                        selected: provider.locale.languageCode == 'en',
                        onSelected: (_) => provider.setLocale('en'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Dark Mode
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.dark_mode_rounded),
              title: Text(l10n.tr('dark_mode')),
              value: provider.isDarkMode,
              onChanged: (v) => provider.setDarkMode(v),
            ),
          ),
          const SizedBox(height: 12),

          // Free Local Notifications
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Text(
                      l10n.tr('notifications_section'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    title: Text(l10n.tr('notif_deadlines')),
                    value: provider.notifDeadlines,
                    onChanged: (v) =>
                        provider.updateNotificationSettings(deadlines: v),
                  ),
                  SwitchListTile(
                    title: Text(l10n.tr('notif_exams')),
                    value: provider.notifExams,
                    onChanged: (v) =>
                        provider.updateNotificationSettings(exams: v),
                  ),
                  SwitchListTile(
                    title: Text(l10n.tr('notif_classes')),
                    value: provider.notifClasses,
                    onChanged: (v) =>
                        provider.updateNotificationSettings(classes: v),
                  ),
                  SwitchListTile(
                    title: Text(l10n.tr('notif_evening')),
                    value: provider.notifEvening,
                    onChanged: (v) =>
                        provider.updateNotificationSettings(evening: v),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.notifications_active_rounded),
                      label: Text(l10n.tr('test_notification')),
                      onPressed: () async {
                        await NotificationService.instance.showInstant(
                          title: l10n.tr('app_name'),
                          body: l10n.tr('test_notif_sent'),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.tr('test_notif_sent'))),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Cloudinary Settings
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('cloudinary_section'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _cloudNameCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.tr('cloud_name'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _presetCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.tr('upload_preset'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    icon: const Icon(Icons.save_rounded),
                    label: Text(l10n.tr('save')),
                    onPressed: () async {
                      await provider.saveCloudinaryConfig(
                        cloudName: _cloudNameCtrl.text,
                        uploadPreset: _presetCtrl.text,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.tr('saved'))),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
