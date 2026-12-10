import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/class_group.dart';
import '../providers/app_provider.dart';
import '../services/firebase_group_service.dart';
import 'group_detail_screen.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _isSignUp = false;
  bool _busy = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fb = FirebaseGroupService.instance;

    if (!fb.isReady) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.tr('groups_title'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 56,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.tr('groups_title'),
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.tr('firebase_not_configured'),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return StreamBuilder<User?>(
      stream: fb.authStateChanges(),
      builder: (context, authSnap) {
        final user = authSnap.data;
        if (user == null) {
          return _buildAuthView(context, l10n);
        }
        return _buildGroupsList(context, l10n, user);
      },
    );
  }

  Widget _buildAuthView(BuildContext context, AppLocalizations l10n) {
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('groups_title'))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.groups_rounded,
                      size: 52,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isSignUp ? l10n.tr('sign_up') : l10n.tr('sign_in'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    if (_isSignUp) ...[
                      TextField(
                        controller: _nameCtrl,
                        decoration:
                            InputDecoration(labelText: l10n.tr('full_name')),
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(labelText: l10n.tr('email')),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration:
                          InputDecoration(labelText: l10n.tr('password')),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _busy ? null : _handleEmailAuth,
                      child: _busy
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _isSignUp
                                  ? l10n.tr('sign_up')
                                  : l10n.tr('sign_in'),
                            ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _handleGoogleSignIn,
                      icon: const Icon(Icons.login_rounded),
                      label: Text(l10n.tr('sign_in_google')),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => setState(() => _isSignUp = !_isSignUp),
                      child: Text(
                        _isSignUp ? l10n.tr('sign_in') : l10n.tr('sign_up'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupsList(
    BuildContext context,
    AppLocalizations l10n,
    User user,
  ) {
    final fb = FirebaseGroupService.instance;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('groups_title')),
        actions: [
          IconButton(
            tooltip: l10n.tr('join_group'),
            icon: const Icon(Icons.group_add_rounded),
            onPressed: () => _showJoinGroupDialog(context),
          ),
          IconButton(
            tooltip: l10n.tr('sign_out'),
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await fb.signOut();
              if (context.mounted) {
                context.read<AppProvider>().startGroupAssignmentSync();
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateGroupDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.tr('create_group')),
      ),
      body: StreamBuilder<List<ClassGroup>>(
        stream: fb.watchMyGroups(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final groups = snap.data ?? const [];
          if (groups.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.tr('no_groups')),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _showJoinGroupDialog(context),
                    icon: const Icon(Icons.vpn_key_rounded),
                    label: Text(l10n.tr('join_group')),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final g = groups[index];
              final isAdmin = g.isAdmin(user.uid);
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(
                      g.name.isNotEmpty ? g.name[0].toUpperCase() : 'G',
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          g.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (isAdmin)
                        Chip(
                          label: Text(
                            l10n.tr('admin_badge'),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Text(
                    '${l10n.tr('invite_code')}: ${g.inviteCode} • ${g.memberIds.length} ${l10n.tr('members')}',
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => GroupDetailScreen(group: g),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _handleEmailAuth() async {
    setState(() => _busy = true);
    try {
      final fb = FirebaseGroupService.instance;
      if (_isSignUp) {
        await fb.signUpWithEmail(
          name: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passCtrl.text,
        );
      } else {
        await fb.signInWithEmail(
          email: _emailCtrl.text,
          password: _passCtrl.text,
        );
      }
      if (mounted) {
        context.read<AppProvider>().startGroupAssignmentSync();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _busy = true);
    try {
      await FirebaseGroupService.instance.signInWithGoogle();
      if (mounted) {
        context.read<AppProvider>().startGroupAssignmentSync();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showCreateGroupDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tr('create_group')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(labelText: l10n.tr('group_name')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              decoration: InputDecoration(labelText: l10n.tr('description')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.tr('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              try {
                await FirebaseGroupService.instance.createGroup(
                  name: nameCtrl.text,
                  description: descCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: Text(l10n.tr('save')),
          ),
        ],
      ),
    );
  }

  Future<void> _showJoinGroupDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final codeCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tr('join_group')),
        content: TextField(
          controller: codeCtrl,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(labelText: l10n.tr('invite_code')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.tr('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              if (codeCtrl.text.trim().isEmpty) return;
              try {
                final joined = await FirebaseGroupService.instance
                    .joinGroupByCode(codeCtrl.text);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  if (joined == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.tr('invite_code'))),
                    );
                  } else {
                    context.read<AppProvider>().startGroupAssignmentSync();
                  }
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
            child: Text(l10n.tr('join_group')),
          ),
        ],
      ),
    );
  }
}
