import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets.dart';
import 'report_card.dart';
import 'students_screen.dart';

class StudentDetailPage extends StatelessWidget {
  const StudentDetailPage({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final Student? student = store.studentById(studentId);
    if (student == null) {
      return const Scaffold(
        body: EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Student not found',
          message: 'This record may have been deleted.',
        ),
      );
    }
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(student.name),
          actions: <Widget>[
            if (store.canEditRecords)
              IconButton(
                tooltip: 'Edit student',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => StudentFormScreen(student: student))),
              ),
          ],
        ),
        body: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: AppCard(
                child: Row(
                  children: <Widget>[
                    Avatar(name: student.name, size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(student.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 16)),
                          const SizedBox(height: 3),
                          Text(
                            '${store.className(student.classId)} · Roll ${student.rollNo.isEmpty ? "-" : student.rollNo}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: <Widget>[
                              StatusPill(
                                text: student.status,
                                color: student.status == 'Active'
                                    ? const Color(0xFF12805C)
                                    : const Color(0xFF757575),
                              ),
                              const SizedBox(width: 6),
                              StatusPill(
                                text: percentText(store.attendancePercent(student.id)),
                                color: store.attendancePercent(student.id) >= 75
                                    ? const Color(0xFF12805C)
                                    : const Color(0xFFC62828),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: <Widget>[
                Tab(text: 'Profile'),
                Tab(text: 'Attendance'),
                Tab(text: 'Marks'),
                Tab(text: 'Fees'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: <Widget>[
                  StudentProfileView(studentId: studentId),
                  StudentAttendanceView(studentId: studentId),
                  StudentMarksView(studentId: studentId),
                  StudentFeesView(studentId: studentId),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Profile
// ---------------------------------------------------------------------------

class StudentProfileView extends StatelessWidget {
  const StudentProfileView({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final Student? s = store.studentById(studentId);
    if (s == null) {
      return const EmptyState(icon: Icons.person_off_outlined, title: 'No record');
    }
    final List<FeeRecord> myFees = store.feesOf(s.id);
    final double due = myFees.fold<double>(0, (double a, FeeRecord f) => a + f.due);
    final List<Exam> classExams = store.examsFor(s.classId);
    final ReportCard? latest =
        classExams.isEmpty ? null : store.reportCard(classExams.first.id, s.id);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: <Widget>[
        AppCard(
          child: Column(
            children: <Widget>[
              DetailRow(label: 'Admission no', value: s.admissionNo),
              DetailRow(label: 'Class', value: store.className(s.classId)),
              DetailRow(label: 'Roll number', value: s.rollNo),
              DetailRow(label: 'Date of birth', value: prettyDate(s.dob)),
              DetailRow(label: 'Gender', value: s.gender),
              DetailRow(label: 'Status', value: s.status),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const SectionTitle('Guardian'),
        AppCard(
          child: Column(
            children: <Widget>[
              DetailRow(label: 'Name', value: s.guardianName),
              DetailRow(label: 'Phone', value: s.guardianPhone),
              DetailRow(label: 'Email', value: s.email),
              DetailRow(label: 'Address', value: s.address),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const SectionTitle('At a glance'),
        Row(
          children: <Widget>[
            Expanded(
              child: StatCard(
                label: 'Attendance',
                value: percentText(store.attendancePercent(s.id)),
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
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) =>
                  ReportCardPage(examId: latest.examId, studentId: s.id),
            )),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(latest.examName,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(
                        '${percentText(latest.percentage)} · Grade ${latest.grade}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Attendance
// ---------------------------------------------------------------------------

class StudentAttendanceView extends StatelessWidget {
  const StudentAttendanceView({
    super.key,
    required this.studentId,
    this.asPage = false,
  });

  final String studentId;
  final bool asPage;

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final List<AttendanceRecord> list = store.attendanceOf(studentId);
    final int present = list.where((AttendanceRecord a) => a.present).length;
    final int absent = list.length - present;
    final double pct = list.isEmpty ? 0 : (present / list.length) * 100;

    final Widget body = ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: StatCard(
                label: 'Present',
                value: '$present',
                icon: Icons.check_circle_outline,
                color: const Color(0xFF12805C),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                label: 'Absent',
                value: '$absent',
                icon: Icons.cancel_outlined,
                color: const Color(0xFFC62828),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                label: 'Overall',
                value: percentText(pct),
                icon: Icons.percent,
                color: pct >= 75 ? const Color(0xFF12805C) : const Color(0xFFB26A00),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const SectionTitle('Daily record'),
        if (list.isEmpty)
          const EmptyState(
            icon: Icons.event_busy,
            title: 'No attendance yet',
            message: 'Attendance marked by the class teacher will appear here.',
          )
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                for (int i = 0; i < list.length; i++)
                  Container(
                    decoration: BoxDecoration(
                      border: i == list.length - 1
                          ? null
                          : Border(
                              bottom: BorderSide(
                                  color: Theme.of(context).colorScheme.outlineVariant)),
                    ),
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        list[i].present
                            ? Icons.check_circle
                            : Icons.cancel_outlined,
                        color: list[i].present
                            ? const Color(0xFF12805C)
                            : const Color(0xFFC62828),
                        size: 20,
                      ),
                      title: Text(prettyDate(list[i].date),
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text(_dayName(list[i].date),
                          style: const TextStyle(fontSize: 11)),
                      trailing: StatusPill(
                        text: list[i].present ? 'Present' : 'Absent',
                        color: list[i].present
                            ? const Color(0xFF12805C)
                            : const Color(0xFFC62828),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );

    if (!asPage) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('My attendance')),
      body: body,
    );
  }

  String _dayName(String date) {
    final DateTime d = parseYmd(date);
    if (d.year == 2000) return '';
    return kDayNames[(d.weekday - 1).clamp(0, 5)];
  }
}

// ---------------------------------------------------------------------------
// Marks
// ---------------------------------------------------------------------------

class StudentMarksView extends StatelessWidget {
  const StudentMarksView({
    super.key,
    required this.studentId,
    this.asPage = false,
  });

  final String studentId;
  final bool asPage;

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final Student? s = store.studentById(studentId);
    final List<Exam> examList = s == null ? <Exam>[] : store.examsFor(s.classId);

    final Widget body = examList.isEmpty
        ? const EmptyState(
            icon: Icons.workspace_premium_outlined,
            title: 'No exams yet',
            message: 'Results appear here once the school publishes an exam.',
          )
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            itemCount: examList.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (BuildContext context, int i) {
              final Exam e = examList[i];
              final ReportCard card = store.reportCard(e.id, studentId);
              final int rank = store.rankInExam(e.id, studentId);
              return AppCard(
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) =>
                      ReportCardPage(examId: e.id, studentId: studentId),
                )),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(e.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14.5)),
                        ),
                        StatusPill(
                          text: 'Grade ${card.grade}',
                          color: card.percentage >= 60
                              ? const Color(0xFF12805C)
                              : const Color(0xFFB26A00),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${prettyDate(e.date)} · ${e.subjects.length} subjects${rank > 0 ? " · Rank #$rank" : ""}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: LinearProgressIndicator(
                              value: (card.percentage / 100).clamp(0, 1),
                              minHeight: 7,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${card.total.toStringAsFixed(0)}/${card.maxTotal.toStringAsFixed(0)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );

    if (!asPage) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('My results')),
      body: body,
    );
  }
}

// ---------------------------------------------------------------------------
// Fees
// ---------------------------------------------------------------------------

class StudentFeesView extends StatelessWidget {
  const StudentFeesView({
    super.key,
    required this.studentId,
    this.asPage = false,
  });

  final String studentId;
  final bool asPage;

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final List<FeeRecord> list = store.feesOf(studentId);
    final double billed = list.fold<double>(0, (double a, FeeRecord f) => a + f.amount);
    final double paid = list.fold<double>(0, (double a, FeeRecord f) => a + f.paid);
    final double due = list.fold<double>(0, (double a, FeeRecord f) => a + f.due);

    final Widget body = ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: <Widget>[
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Fee summary',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  _amount('Billed', billed, const Color(0xFF4A4A4A)),
                  _amount('Paid', paid, const Color(0xFF12805C)),
                  _amount('Due', due, const Color(0xFFC62828)),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: billed == 0 ? 0 : (paid / billed).clamp(0, 1),
                  minHeight: 8,
                  backgroundColor:
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionTitle('Invoices'),
        if (list.isEmpty)
          const EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No fee records',
            message: 'Invoices raised by the office will show up here.',
          )
        else
          ...list.map((FeeRecord f) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(f.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 14)),
                          ),
                          StatusPill(
                            text: f.status,
                            color: feeStatusColor(f.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${inr(f.amount)} · due ${prettyDate(f.dueDate)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      if (f.due > 0) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          '${inr(f.due)} pending',
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFC62828)),
                        ),
                      ] else ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          'Cleared${f.paidOn.isEmpty ? "" : " on ${prettyDate(f.paidOn)}"}${f.method.isEmpty ? "" : " · ${f.method}"}',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF12805C)),
                        ),
                      ],
                      if (store.canEditRecords && f.due > 0) ...<Widget>[
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonalIcon(
                            onPressed: () => _openPayment(context, store, f),
                            icon: const Icon(Icons.payments_outlined, size: 18),
                            label: const Text('Record payment'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              )),
      ],
    );

    if (!asPage) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('My fees')),
      body: body,
    );
  }

  Widget _amount(String label, double value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            inr(value),
            style: TextStyle(
                fontSize: 14.5, fontWeight: FontWeight.w800, color: color),
          ),
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF6B6B6B))),
        ],
      ),
    );
  }

  Future<void> _openPayment(
      BuildContext context, AppStore store, FeeRecord fee) async {
    final TextEditingController amount =
        TextEditingController(text: fee.due.toStringAsFixed(0));
    String method = 'UPI';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx2, StateSetter setSheet) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 0, 20, MediaQuery.of(ctx2).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Record payment',
                      style: Theme.of(ctx2)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('${fee.title} · ${inr(fee.due)} pending',
                      style: Theme.of(ctx2).textTheme.bodySmall),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Amount received',
                      prefixIcon: Icon(Icons.currency_rupee, size: 18),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: <String>['UPI', 'Cash', 'Card', 'Cheque']
                        .map((String m) => ChoiceChip(
                              label: Text(m),
                              selected: method == m,
                              onSelected: (_) => setSheet(() => method = m),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        final double value =
                            double.tryParse(amount.text.trim()) ?? 0;
                        if (value <= 0) return;
                        store.recordPayment(fee.id, value, method);
                        Navigator.of(ctx2).pop();
                        AppSnack.show(context, 'Payment recorded');
                      },
                      child: const Text('Save payment'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
