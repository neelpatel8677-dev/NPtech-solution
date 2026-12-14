import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets.dart';
import 'report_card.dart';

class ExamsScreen extends StatefulWidget {
  const ExamsScreen({super.key});

  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen> {
  String _classId = '';

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final List<ClassRoom> classList = store.visibleClasses;
    if (classList.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Exams & marks')),
        body: const EmptyState(
          icon: Icons.class_outlined,
          title: 'No classes assigned',
          message: 'Ask the admin to assign classes to your account.',
        ),
      );
    }
    if (_classId.isEmpty || !classList.any((ClassRoom c) => c.id == _classId)) {
      _classId = classList.first.id;
    }
    final List<Exam> examList = store.examsFor(_classId);

    return Scaffold(
      appBar: AppBar(title: const Text('Exams & marks')),
      floatingActionButton: store.canEditRecords
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ExamFormScreen(classId: _classId))),
              icon: const Icon(Icons.add),
              label: const Text('New exam'),
            )
          : null,
      body: Column(
        children: <Widget>[
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: classList
                  .map((ClassRoom c) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c.title),
                          selected: _classId == c.id,
                          onSelected: (_) => setState(() => _classId = c.id),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Expanded(
            child: examList.isEmpty
                ? const EmptyState(
                    icon: Icons.workspace_premium_outlined,
                    title: 'No exams yet',
                    message: 'Create an exam to start entering marks.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: examList.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext context, int i) {
                      final Exam e = examList[i];
                      final List<Student> roster = store.studentsIn(e.classId);
                      final int entered = roster
                          .where((Student s) =>
                              e.subjects.every((String sub) =>
                                  store.markOf(e.id, s.id, sub) != null))
                          .length;
                      return AppCard(
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) => ExamDetailScreen(examId: e.id))),
                        child: Row(
                          children: <Widget>[
                            Container(
                              height: 44,
                              width: 44,
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.workspace_premium,
                                  color: Theme.of(context).colorScheme.primary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(e.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5)),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${prettyDate(e.date)} · ${e.subjects.length} subjects · max ${e.maxMarks.toStringAsFixed(0)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '$entered of ${roster.length} students marked',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class ExamFormScreen extends StatefulWidget {
  const ExamFormScreen({super.key, this.exam, this.classId = ''});

  final Exam? exam;
  final String classId;

  @override
  State<ExamFormScreen> createState() => _ExamFormScreenState();
}

class _ExamFormScreenState extends State<ExamFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _max;
  late TextEditingController _date;
  String _classId = '';
  final Set<String> _subjects = <String>{};

  @override
  void initState() {
    super.initState();
    final Exam? e = widget.exam;
    _name = TextEditingController(text: e?.name ?? '');
    _max = TextEditingController(text: (e?.maxMarks ?? 100).toStringAsFixed(0));
    _date = TextEditingController(text: e?.date ?? ymd(DateTime.now()));
    _classId = e?.classId ?? widget.classId;
    if (e != null) _subjects.addAll(e.subjects);
  }

  @override
  void dispose() {
    _name.dispose();
    _max.dispose();
    _date.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: parseYmd(_date.text),
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 1),
    );
    if (picked != null) setState(() => _date.text = ymd(picked));
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_classId.isEmpty) {
      AppSnack.show(context, 'Choose a class for this exam.', error: true);
      return;
    }
    if (_subjects.isEmpty) {
      AppSnack.show(context, 'Pick at least one subject.', error: true);
      return;
    }
    final AppStore store = StoreScope.of(context);
    final Exam exam = widget.exam ??
        Exam(
          id: store.newId('e'),
          name: _name.text.trim(),
          classId: _classId,
          date: _date.text,
        );
    exam
      ..name = _name.text.trim()
      ..classId = _classId
      ..date = _date.text
      ..maxMarks = double.tryParse(_max.text.trim()) ?? 100
      ..subjects = _subjects.toList();
    store.upsertExam(exam);
    AppSnack.show(context, 'Exam saved');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final List<ClassRoom> classList = store.visibleClasses;
    return Scaffold(
      appBar: AppBar(title: Text(widget.exam == null ? 'New exam' : 'Edit exam')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: <Widget>[
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Exam name', hintText: 'e.g. Mid Term'),
              validator: (String? v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter an exam name' : null,
            ),
            const SizedBox(height: 12),
            PickerField<ClassRoom>(
              label: 'Class',
              value: classList.where((ClassRoom c) => c.id == _classId).isEmpty
                  ? null
                  : classList.firstWhere((ClassRoom c) => c.id == _classId),
              options: classList,
              labelOf: (ClassRoom c) => c.title,
              icon: Icons.class_outlined,
              onChanged: (ClassRoom c) => setState(() => _classId = c.id),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Exam date',
                        suffixIcon: Icon(Icons.calendar_today, size: 18),
                      ),
                      child: Text(prettyDate(_date.text)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _max,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max marks'),
                    validator: (String? v) {
                      final double? d = double.tryParse((v ?? '').trim());
                      if (d == null || d <= 0) return 'Enter max marks';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const SectionTitle('Subjects'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kSubjectChoices.map((String s) {
                final bool on = _subjects.contains(s);
                return FilterChip(
                  label: Text(s),
                  selected: on,
                  onSelected: (bool v) => setState(() {
                    if (v) {
                      _subjects.add(s);
                    } else {
                      _subjects.remove(s);
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check),
                label: const Text('Save exam'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ExamDetailScreen extends StatelessWidget {
  const ExamDetailScreen({super.key, required this.examId});

  final String examId;

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final Exam? exam = store.examById(examId);
    if (exam == null) {
      return const Scaffold(
        body: EmptyState(icon: Icons.error_outline, title: 'Exam not found'),
      );
    }
    final List<Student> roster = store.studentsIn(exam.classId);
    final List<Student> ranked = List<Student>.of(roster)
      ..sort((Student a, Student b) => store
          .reportCard(exam.id, b.id)
          .total
          .compareTo(store.reportCard(exam.id, a.id).total));

    return Scaffold(
      appBar: AppBar(
        title: Text(exam.name),
        actions: <Widget>[
          if (store.canEditRecords) ...<Widget>[
            IconButton(
              tooltip: 'Edit exam',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ExamFormScreen(exam: exam))),
            ),
            IconButton(
              tooltip: 'Delete exam',
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (BuildContext ctx) => AlertDialog(
                    title: const Text('Delete exam?'),
                    content: Text(
                        '${exam.name} and all marks recorded for it will be removed.'),
                    actions: <Widget>[
                      TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Cancel')),
                      FilledButton(
                        onPressed: () {
                          store.deleteExam(exam.id);
                          Navigator.of(ctx).pop();
                          Navigator.of(context).pop();
                        },
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('${store.className(exam.classId)} · ${prettyDate(exam.date)}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  'Max ${exam.maxMarks.toStringAsFixed(0)} per subject · ${exam.subjects.join(", ")}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionTitle('Marks · ${roster.length} students'),
          ...ranked.asMap().entries.map((MapEntry<int, Student> entry) {
            final Student s = entry.value;
            final ReportCard card = store.reportCard(exam.id, s.id);
            final bool complete = exam.subjects
                .every((String sub) => store.markOf(exam.id, s.id, sub) != null);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => MarksEntryPage(examId: exam.id, studentId: s.id),
                )),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 26,
                      child: Text('${entry.key + 1}',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Theme.of(context).colorScheme.outline)),
                    ),
                    Avatar(name: s.name, size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(s.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13.5)),
                          Text(
                            complete
                                ? '${card.total.toStringAsFixed(0)}/${card.maxTotal.toStringAsFixed(0)} · ${percentText(card.percentage)}'
                                : 'Marks pending',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: complete
                                  ? Theme.of(context).colorScheme.onSurfaceVariant
                                  : const Color(0xFFB26A00),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusPill(
                      text: complete ? card.grade : '--',
                      color: complete
                          ? (card.percentage >= 40
                              ? const Color(0xFF12805C)
                              : const Color(0xFFC62828))
                          : const Color(0xFF757575),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Report card',
                      icon: const Icon(Icons.description_outlined, size: 20),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ReportCardPage(examId: exam.id, studentId: s.id),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class MarksEntryPage extends StatefulWidget {
  const MarksEntryPage({super.key, required this.examId, required this.studentId});

  final String examId;
  final String studentId;

  @override
  State<MarksEntryPage> createState() => _MarksEntryPageState();
}

class _MarksEntryPageState extends State<MarksEntryPage> {
  final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{};
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final AppStore store = StoreScope.of(context);
    final Exam? exam = store.examById(widget.examId);
    if (exam != null) {
      for (final String subject in exam.subjects) {
        final double? value = store.markOf(widget.examId, widget.studentId, subject);
        _controllers[subject] = TextEditingController(
            text: value == null ? '' : value.toStringAsFixed(0));
      }
    }
  }

  @override
  void dispose() {
    for (final TextEditingController c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final Exam? exam = store.examById(widget.examId);
    final Student? student = store.studentById(widget.studentId);
    if (exam == null || student == null) {
      return const Scaffold(
        body: EmptyState(icon: Icons.error_outline, title: 'Not found'),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(student.name, overflow: TextOverflow.ellipsis),
        actions: <Widget>[
          IconButton(
            tooltip: 'Report card',
            icon: const Icon(Icons.description_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) =>
                  ReportCardPage(examId: exam.id, studentId: student.id),
            )),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: <Widget>[
          AppCard(
            child: Row(
              children: <Widget>[
                Avatar(name: student.name, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(student.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14.5)),
                      Text(
                        '${exam.name} · ${store.className(exam.classId)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionTitle('Marks out of ${exam.maxMarks.toStringAsFixed(0)}'),
          ...exam.subjects.map((String subject) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: _controllers[subject],
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: subject,
                    suffixText: '/ ${exam.maxMarks.toStringAsFixed(0)}',
                  ),
                ),
              )),
          const SizedBox(height: 8),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: () {
                for (final MapEntry<String, TextEditingController> entry
                    in _controllers.entries) {
                  final String raw = entry.value.text.trim();
                  if (raw.isEmpty) continue;
                  double value = double.tryParse(raw) ?? 0;
                  if (value < 0) value = 0;
                  if (value > exam.maxMarks) value = exam.maxMarks;
                  store.setMark(exam.id, student.id, entry.key, value);
                }
                AppSnack.show(context, 'Marks saved for ${student.name}');
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save marks'),
            ),
          ),
        ],
      ),
    );
  }
}
