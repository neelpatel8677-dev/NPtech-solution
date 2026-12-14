import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets.dart';

class ReportCardPage extends StatelessWidget {
  const ReportCardPage({super.key, required this.examId, required this.studentId});

  final String examId;
  final String studentId;

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final ReportCard card = store.reportCard(examId, studentId);
    final int rank = store.rankInExam(examId, studentId);
    final Student? student = store.studentById(studentId);
    final ThemeData theme = Theme.of(context);
    final bool passed = card.percentage >= 40;

    return Scaffold(
      appBar: AppBar(title: const Text('Report card')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[Color(0xFF2F5BEA), Color(0xFF1B3FA8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  card.examName.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  card.studentName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${card.className} · ${prettyDate(card.examDate)}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    _headStat('Total', '${card.total.toStringAsFixed(0)}/${card.maxTotal.toStringAsFixed(0)}'),
                    const SizedBox(width: 22),
                    _headStat('Percent', percentText(card.percentage)),
                    const SizedBox(width: 22),
                    _headStat('Grade', card.grade),
                    if (rank > 0) ...<Widget>[
                      const SizedBox(width: 22),
                      _headStat('Rank', '#$rank'),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionTitle('Subject marks'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                for (int i = 0; i < card.results.length; i++)
                  _subjectRow(context, card.results[i], i == card.results.length - 1),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text('Result',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                    StatusPill(
                      text: passed ? 'PASS' : 'FAIL',
                      color: passed
                          ? const Color(0xFF12805C)
                          : const Color(0xFFC62828),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${card.remark} · ${percentText(card.percentage)} overall in ${card.results.length} subjects.',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.5),
                ),
                const SizedBox(height: 12),
                Divider(color: theme.colorScheme.outlineVariant),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text('Class teacher remark',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  passed
                      ? 'Promoted to the next assessment. Keep up the consistency.'
                      : 'Extra support recommended in weak subjects before the next exam.',
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
          if (student != null) ...<Widget>[
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Admission ${student.admissionNo} · Roll ${student.rollNo}',
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _headStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: 10.5,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }

  Widget _subjectRow(BuildContext context, SubjectResult r, bool last) {
    final ThemeData theme = Theme.of(context);
    final double pct = r.max == 0 ? 0 : (r.obtained / r.max) * 100;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(
                bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(r.subject,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (pct / 100).clamp(0, 1),
                    minHeight: 5,
                    backgroundColor:
                        theme.colorScheme.primary.withValues(alpha: 0.10),
                    color: pct >= 40
                        ? theme.colorScheme.primary
                        : const Color(0xFFC62828),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 54,
            child: Text(
              '${r.obtained.toStringAsFixed(0)}/${r.max.toStringAsFixed(0)}',
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 34,
            child: Text(
              gradeFor(pct),
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
                color: pct >= 40
                    ? const Color(0xFF12805C)
                    : const Color(0xFFC62828),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
