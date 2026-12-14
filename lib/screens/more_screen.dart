import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'settings_screen.dart';
import 'student_detail.dart';
import 'teachers_screen.dart';
import 'timetable_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          if (store.isStudentUser)
            _tile(
              context,
              icon: Icons.badge_outlined,
              title: 'My profile',
              subtitle: 'Personal details and guardian contact',
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) =>
                    StudentDetailPage(studentId: store.selfStudent?.id ?? ''),
              )),
            ),
          if (store.isAdmin)
            _tile(
              context,
              icon: Icons.co_present_outlined,
              title: 'Teachers',
              subtitle: '${store.teachers.length} teaching staff',
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const TeachersScreen())),
            ),
          if (store.isAdmin)
            _tile(
              context,
              icon: Icons.class_outlined,
              title: 'Classes & sections',
              subtitle: '${store.classes.length} classes',
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ClassesScreen())),
            ),
          _tile(
            context,
            icon: Icons.calendar_month_outlined,
            title: 'Timetable',
            subtitle: 'Period wise weekly schedule',
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const TimetableScreen())),
          ),
          _tile(
            context,
            icon: Icons.settings_outlined,
            title: 'Settings & backup',
            subtitle: 'Export data, reset demo, about',
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(Icons.info_outline, size: 18),
                    const SizedBox(width: 8),
                    Text('About',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '$kAppName works fully offline. Student records, attendance, marks and fees are stored on this device and can be exported from Settings.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      height: 1.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                Text(kBuildStamp,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => store.signOut(),
            child: Row(
              children: <Widget>[
                const Icon(Icons.logout, size: 18, color: Color(0xFFC62828)),
                const SizedBox(width: 10),
                Text('Sign out',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.error)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon,
                  size: 20, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
