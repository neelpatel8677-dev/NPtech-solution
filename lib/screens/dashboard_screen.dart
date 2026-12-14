import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets.dart';
import 'attendance_screen.dart';
import 'exams_screen.dart';
import 'fees_screen.dart';
import 'students_screen.dart';
import 'timetable_screen.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final AppUser? user = store.currentUser;
    final String today = ymd(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              _greeting(),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            Text(
              user?.name ?? 'Guest',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Center(child: Avatar(name: user?.name ?? '?', size: 36)),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => store.signOut(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: <Widget>[
          _roleBanner(context, store),
          const SizedBox(height: 14),
          if (store.isStudentUser) ..._studentBody(context, store, today)
          else ..._staffBody(context, store, today),
        ],
      ),
    );
  }

  String _greeting() {
    final int h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Widget _roleBanner(BuildContext context, AppStore store) {
    final String label = store.currentUser == null
        ? ''
        : roleLabel(store.currentUser!.role);
    final String sub = store.isStudentUser
        ? 'Class ${store.className(store.selfStudent?.classId)}'
        : store.isTeacher
            ? '${store.visibleClasses.length} classes assigned'
            : 'Full school access';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[kBrand, kBrandDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 11,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  sub,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  prettyDate(ymd(DateTime.now())),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            store.isAdmin
                ? Icons.admin_panel_settings
                : store.isTeacher
                    ? Icons.co_present
                    : Icons.school,
            color: Colors.white.withValues(alpha: 0.9),
            size: 40,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Student / parent view
  // ---------------------------------------------------------------------------

  List<Widget> _studentBody(BuildContext context, AppStore store, String today) {
    final Student? me = store.selfStudent;
    if (me == null) {
      return <Widget>[
        const EmptyState(
          icon: Icons.person_off_outlined,
          title: 'No student record linked',
          message: 'Ask the school office to link this account to a student.',
        ),
      ];
    }
    final double att = store.attendancePercent(me.id);
    final List<FeeRecord> myFees = store.feesOf(me.id);
    final double due = myFees.fold<double>(0, (double a, FeeRecord f) => a + f.due);
    final List<Exam> classExams = store.examsFor(me.classId);
    final ReportCard? latest =
        classExams.isEmpty ? null : store.reportCard(classExams.first.id, me.id);
    final List<TimetableSlot> todays =
        store.slotsFor(me.classId, DateTime.now().weekday);

    return <Widget>[
      Row(
        children: <Widget>[
          Expanded(
            child: StatCard(
              label: 'Attendance',
              value: percentText(att),
              icon: Icons.fact_check_outlined,
              color: const Color(0xFF12805C),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatCard(
              label: 'Fees due',
              value: inr(due),
              icon: Icons.receipt_long_outlined,
              color: due > 0 ? const Color(0xFFC62828) : const Color(0xFF12805C),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (latest != null)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${latest.examName} result',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  StatusPill(
                    text: 'Grade ${latest.grade}',
                    color: latest.percentage >= 60
                        ? const Color(0xFF12805C)
                        : const Color(0xFFB26A00),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Text(
                    '${latest.total.toStringAsFixed(0)} / ${latest.maxTotal.toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800, letterSpacing: -0.5),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${percentText(latest.percentage)} · ${latest.remark}',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (latest.percentage / 100).clamp(0, 1),
                  minHeight: 8,
                  backgroundColor:
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 16),
      SectionTitle('Today · ${kDayNames[(DateTime.now().weekday - 1).clamp(0, 5)]}'),
      AppCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: todays.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(14),
                child: Text('No classes scheduled today.'),
              )
            : Column(
                children: todays.map((TimetableSlot s) {
                  return ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 15,
                      backgroundColor:
                          Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                      child: Text(
                        '${s.period}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    title: Text(s.subject,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('Period ${s.period}'),
                  );
                }).toList(),
              ),
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Admin / teacher view
  // ---------------------------------------------------------------------------

  List<Widget> _staffBody(BuildContext context, AppStore store, String today) {
    final int studentCount = store.isTeacher
        ? store.visibleClasses
            .fold<int>(0, (int a, ClassRoom c) => a + store.studentsIn(c.id).length)
        : store.activeStudents.length;
    final double att = store.schoolAttendancePercent(today);

    return <Widget>[
      Row(
        children: <Widget>[
          Expanded(
            child: StatCard(
              label: 'Students',
              value: '$studentCount',
              icon: Icons.groups_outlined,
              color: kBrand,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatCard(
              label: "Today's attendance",
              value: att == 0 ? 'Not marked' : percentText(att),
              icon: Icons.fact_check_outlined,
              color: const Color(0xFF12805C),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: <Widget>[
          Expanded(
            child: StatCard(
              label: store.isAdmin ? 'Fees collected' : 'My classes',
              value: store.isAdmin
                  ? inr(store.feesCollected)
                  : '${store.visibleClasses.length}',
              icon: Icons.account_balance_wallet_outlined,
              color: kAccent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatCard(
              label: store.isAdmin ? 'Fees pending' : 'Exams',
              value: store.isAdmin ? inr(store.feesDue) : '${store.exams.length}',
              icon: Icons.pending_actions_outlined,
              color: store.isAdmin && store.feesDue > 0
                  ? const Color(0xFFC62828)
                  : const Color(0xFF6A4FBF),
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      const SectionTitle('Quick actions'),
      Row(
        children: <Widget>[
          Expanded(
            child: _QuickAction(
              icon: Icons.fact_check,
              label: 'Attendance',
              color: const Color(0xFF12805C),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const AttendanceScreen())),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _QuickAction(
              icon: Icons.workspace_premium,
              label: 'Marks',
              color: kBrand,
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ExamsScreen())),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _QuickAction(
              icon: Icons.receipt_long,
              label: 'Fees',
              color: const Color(0xFFB26A00),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const FeesScreen())),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: <Widget>[
          Expanded(
            child: _QuickAction(
              icon: Icons.person_add_alt_1,
              label: 'Add student',
              color: const Color(0xFF6A4FBF),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const StudentFormScreen())),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _QuickAction(
              icon: Icons.calendar_month,
              label: 'Timetable',
              color: const Color(0xFF00796B),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const TimetableScreen())),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _QuickAction(
              icon: Icons.insights,
              label: 'Class report',
              color: const Color(0xFFC2185B),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const StudentsScreen())),
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      const SectionTitle('Class snapshot'),
      ...store.visibleClasses.map((ClassRoom c) {
        final List<Student> list = store.studentsIn(c.id);
        final double pct = store.classAttendancePercent(c.id, today);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            child: Row(
              children: <Widget>[
                Avatar(name: c.title, size: 40, color: kBrand),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(c.title,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        '${list.length} students · room ${c.room.isEmpty ? "-" : c.room}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                StatusPill(
                  text: pct == 0 ? 'Not marked' : percentText(pct),
                  color: pct >= 75
                      ? const Color(0xFF12805C)
                      : pct == 0
                          ? const Color(0xFF757575)
                          : const Color(0xFFC62828),
                ),
              ],
            ),
          ),
        );
      }),
    ];
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: Column(
        children: <Widget>[
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
