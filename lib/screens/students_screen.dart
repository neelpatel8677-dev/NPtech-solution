import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets.dart';
import 'student_detail.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final TextEditingController _search = TextEditingController();
  String _classId = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final List<ClassRoom> classList = store.visibleClasses;
    final List<Student> list =
        store.searchStudents(_search.text, classId: _classId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        actions: <Widget>[
          if (store.canEditRecords)
            IconButton(
              tooltip: 'Add student',
              icon: const Icon(Icons.person_add_alt_1),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const StudentFormScreen())),
            ),
        ],
      ),
      floatingActionButton: store.canEditRecords
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const StudentFormScreen())),
              icon: const Icon(Icons.add),
              label: const Text('Add student'),
            )
          : null,
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search name, admission no, guardian',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: <Widget>[
                _classChip(store, ''),
                ...classList.map((ClassRoom c) => _classChip(store, c.id)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Row(
              children: <Widget>[
                Text(
                  '${list.length} ${list.length == 1 ? "student" : "students"}',
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(
                    icon: Icons.search_off,
                    title: 'No students found',
                    message: 'Try a different name, or clear the filters.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext context, int i) {
                      final Student s = list[i];
                      final double att = store.attendancePercent(s.id);
                      return AppCard(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => StudentDetailPage(studentId: s.id),
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Avatar(name: s.name),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(s.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5)),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${store.className(s.classId)} · Roll ${s.rollNo.isEmpty ? "-" : s.rollNo}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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
                                    s.admissionNo,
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
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: <Widget>[
                                StatusPill(
                                  text: percentText(att),
                                  color: att >= 75
                                      ? const Color(0xFF12805C)
                                      : const Color(0xFFC62828),
                                ),
                                const SizedBox(height: 6),
                                Icon(Icons.chevron_right,
                                    size: 18,
                                    color:
                                        Theme.of(context).colorScheme.outline),
                              ],
                            ),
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

  Widget _classChip(AppStore store, String id) {
    final bool selected = _classId == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(id.isEmpty ? 'All classes' : store.className(id)),
        selected: selected,
        onSelected: (_) => setState(() => _classId = id),
      ),
    );
  }
}

class StudentFormScreen extends StatefulWidget {
  const StudentFormScreen({super.key, this.student});

  final Student? student;

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _admission;
  late TextEditingController _roll;
  late TextEditingController _guardian;
  late TextEditingController _phone;
  late TextEditingController _email;
  late TextEditingController _address;
  late TextEditingController _dob;
  String _classId = '';
  String _gender = 'Male';
  String _status = 'Active';

  bool get isEdit => widget.student != null;

  @override
  void initState() {
    super.initState();
    final Student? s = widget.student;
    _name = TextEditingController(text: s?.name ?? '');
    _admission = TextEditingController(
        text: s?.admissionNo ??
            'SMS-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000}');
    _roll = TextEditingController(text: s?.rollNo ?? '');
    _guardian = TextEditingController(text: s?.guardianName ?? '');
    _phone = TextEditingController(text: s?.guardianPhone ?? '');
    _email = TextEditingController(text: s?.email ?? '');
    _address = TextEditingController(text: s?.address ?? '');
    _dob = TextEditingController(text: s?.dob ?? '');
    _classId = s?.classId ?? '';
    _gender = s?.gender ?? 'Male';
    _status = s?.status ?? 'Active';
  }

  @override
  void dispose() {
    _name.dispose();
    _admission.dispose();
    _roll.dispose();
    _guardian.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    _dob.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dob.text.isEmpty ? DateTime(now.year - 12) : parseYmd(_dob.text),
      firstDate: DateTime(2000),
      lastDate: now,
      helpText: 'Date of birth',
    );
    if (picked != null) {
      setState(() => _dob.text = ymd(picked));
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final AppStore store = StoreScope.of(context);
    if (_classId.isEmpty) {
      AppSnack.show(context, 'Please choose a class.', error: true);
      return;
    }
    final Student student = widget.student ??
        Student(
          id: store.newId('s'),
          admissionNo: _admission.text.trim(),
          name: _name.text.trim(),
          classId: _classId,
        );
    student
      ..name = _name.text.trim()
      ..admissionNo = _admission.text.trim()
      ..classId = _classId
      ..rollNo = _roll.text.trim()
      ..gender = _gender
      ..dob = _dob.text.trim()
      ..guardianName = _guardian.text.trim()
      ..guardianPhone = _phone.text.trim()
      ..email = _email.text.trim()
      ..address = _address.text.trim()
      ..status = _status;

    store.upsertStudent(student);

    // Give every student a login account (default password student123).
    final bool hasAccount = store.users.any((AppUser u) =>
        u.role == Role.student && u.linkedId == student.id);
    if (!hasAccount && student.email.isNotEmpty) {
      store.users.add(AppUser(
        id: store.newId('u'),
        name: student.name,
        email: student.email,
        password: 'student123',
        role: Role.student,
        linkedId: student.id,
      ));
      store.upsertStudent(student);
    }

    AppSnack.show(context, isEdit ? 'Student updated' : 'Student added');
    Navigator.of(context).pop();
  }

  void _delete() {
    final AppStore store = StoreScope.of(context);
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Delete student?'),
        content: Text(
            '${widget.student?.name ?? "This student"} and their attendance, marks and fees will be removed. This cannot be undone.'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              store.deleteStudent(widget.student!.id);
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
              AppSnack.show(context, 'Student deleted');
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final List<ClassRoom> classList = store.classes;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit student' : 'New student'),
        actions: <Widget>[
          if (isEdit)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: <Widget>[
            const SectionTitle('Basic details'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (String? v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter the student name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _admission,
              decoration: const InputDecoration(labelText: 'Admission number'),
            ),
            const SizedBox(height: 12),
            PickerField<ClassRoom>(
              label: 'Class',
              value: classList.where((ClassRoom c) => c.id == _classId).firstOrNull,
              options: classList,
              labelOf: (ClassRoom c) => c.title,
              icon: Icons.class_outlined,
              onChanged: (ClassRoom c) => setState(() => _classId = c.id),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    controller: _roll,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Roll number'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PickerField<String>(
                    label: 'Gender',
                    value: _gender,
                    options: const <String>['Male', 'Female', 'Other'],
                    labelOf: (String v) => v,
                    onChanged: (String v) => setState(() => _gender = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date of birth',
                  prefixIcon: Icon(Icons.cake_outlined, size: 18),
                  suffixIcon: Icon(Icons.calendar_today, size: 18),
                ),
                child: Text(_dob.text.isEmpty ? 'Select date' : prettyDate(_dob.text)),
              ),
            ),
            const SizedBox(height: 18),
            const SectionTitle('Guardian & contact'),
            TextFormField(
              controller: _guardian,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Parent / guardian name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Guardian phone'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Student email (used for login)',
                prefixIcon: Icon(Icons.alternate_email, size: 18),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              maxLines: 2,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
            const SizedBox(height: 12),
            PickerField<String>(
              label: 'Status',
              value: _status,
              options: const <String>['Active', 'Inactive'],
              labelOf: (String v) => v,
              onChanged: (String v) => setState(() => _status = v),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check),
                label: Text(isEdit ? 'Save changes' : 'Add student'),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'Student logins use password student123',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
