import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final AppUser? user = store.currentUser;
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & backup')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: <Widget>[
          AppCard(
            child: Row(
              children: <Widget>[
                Avatar(name: user?.name ?? '?', size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(user?.name ?? '',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(user?.email ?? '',
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 4),
                      StatusPill(
                        text: user == null ? '' : roleLabel(user.role),
                        color: kBrand,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionTitle('Data & backup'),
          AppCard(
            child: Column(
              children: <Widget>[
                _row(
                  context,
                  icon: Icons.copy_all_outlined,
                  title: 'Copy backup to clipboard',
                  subtitle:
                      '${store.students.length} students · ${store.attendance.length} attendance rows · ${store.marks.length} marks',
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: store.exportJson()));
                    if (context.mounted) {
                      AppSnack.show(context, 'Backup JSON copied to clipboard');
                    }
                  },
                ),
                Divider(color: theme.colorScheme.outlineVariant, height: 1),
                _row(
                  context,
                  icon: Icons.download_outlined,
                  title: 'Restore from backup',
                  subtitle: 'Paste a backup JSON to replace current data',
                  onTap: () => _restore(context, store),
                ),
                Divider(color: theme.colorScheme.outlineVariant, height: 1),
                _row(
                  context,
                  icon: Icons.restart_alt,
                  title: 'Reset to demo data',
                  subtitle: 'Restores the sample school and accounts',
                  onTap: () => _reset(context, store),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionTitle('Storage'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(Icons.sd_storage_outlined, size: 18),
                    const SizedBox(width: 8),
                    Text('Local device storage',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  store.storagePath ??
                      'Data file path is created when the app first saves.',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                if (store.storageError != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    'Last storage error: ${store.storageError}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionTitle('About'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const DetailRow(label: 'App', value: kAppName),
                const DetailRow(label: 'Version', value: kAppVersion),
                const DetailRow(label: 'Build', value: kBuildStamp),
                const DetailRow(label: 'Platforms', value: 'Android · iOS'),
                const DetailRow(label: 'Mode', value: 'Offline first'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () => store.signOut(),
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Sign out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.4)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final ThemeData theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, size: 20),
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
      subtitle: Text(subtitle, style: theme.textTheme.labelSmall),
      trailing: const Icon(Icons.chevron_right, size: 18),
      onTap: onTap,
    );
  }

  void _reset(BuildContext context, AppStore store) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Reset to demo data?'),
        content: const Text(
            'Every change you made will be replaced by the sample school data. This cannot be undone.'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              store.resetDemoData();
              Navigator.of(ctx).pop();
              AppSnack.show(context, 'Demo data restored');
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _restore(BuildContext context, AppStore store) {
    final TextEditingController controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Restore from backup'),
        content: TextField(
          controller: controller,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Paste the backup JSON here',
          ),
        ),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final bool ok = store.importJson(controller.text);
              Navigator.of(ctx).pop();
              AppSnack.show(context,
                  ok ? 'Backup restored' : 'That JSON could not be read',
                  error: !ok);
            },
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }
}
