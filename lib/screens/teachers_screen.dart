import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

class TeachersScreen extends StatelessWidget {
  const TeachersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final List<Teacher> list = List<Teacher>.of(store.teachers)
      ..sort((Teacher a, Teacher b) => a.name.compareTo(b.name));

    return Scaffold(
      appBar: AppBar(title: const Text('Teachers')),
      floatingActionButton: store.isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const TeacherFormScreen())),
              icon: const Icon(Icons.add),
              label: const Text('Add teacher'),
            )
          : null,
      body: list.isEmpty
          ? const EmptyState(
              icon: Icons.co_present_outlined,
              title: 'No teachers yet',
              message: 'Add teaching staff to assign subjects and timetable slots.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (BuildContext context, int i) {
                final Teacher t = list[i];
                return AppCard(
                  onTap: store.isAdmin
                      ? () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => TeacherFormScreen(teacher: t)))
                      : null,
                  child: Row(
                    children: <Widget>[
                      Avatar(name: t.name, color: const Color(0xFF6A4FBF)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(t.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 14.5)),
                            const SizedBox(height: 2),
                            Text(
                              t.subject.isEmpty ? 'No subject' : t.subject,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              t.classIds.isEmpty
                                  ? 'No classes assigned'
                                  : t.classIds
                                      .map((String id) => store.className(id))
                                      .join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
    );
  }
}

class TeacherFormScreen extends StatefulWidget {
  const TeacherFormScreen({super.key, this.teacher});

  final Teacher? teacher;

  @override
  State<TeacherFormScreen> createState() => _TeacherFormScreenState();
}

class _TeacherFormScreenState extends State<TeacherFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _subject;
  late TextEditingController _email;
  late TextEditingController _phone;
  final Set<String> _classIds = <String>{};

  @override
  void initState() {
    super.initState();
    final Teacher? t = widget.teacher;
    _name = TextEditingController(text: t?.name ?? '');
    _subject = TextEditingController(text: t?.subject ?? '');
    _email = TextEditingController(text: t?.email ?? '');
    _phone = TextEditingController(text: t?.phone ?? '');
    if (t != null) _classIds.addAll(t.classIds);
  }

  @override
  void dispose() {
    _name.dispose();
    _subject.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.teacher == null ? 'New teacher' : 'Edit teacher'),
        actions: <Widget>[
          if (widget.teacher != null)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                store.deleteTeacher(widget.teacher!.id);
                Navigator.of(context).pop();
                AppSnack.show(context, 'Teacher removed');
              },
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: <Widget>[
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (String? v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _subject,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Subject'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Email (used for login)',
                prefixIcon: Icon(Icons.alternate_email, size: 18),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: 18),
            const SectionTitle('Assigned classes'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: store.classes.map((ClassRoom c) {
                final bool on = _classIds.contains(c.id);
                return FilterChip(
                  label: Text(c.title),
                  selected: on,
                  onSelected: (bool v) => setState(() {
                    if (v) {
                      _classIds.add(c.id);
                    } else {
                      _classIds.remove(c.id);
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: () {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  final Teacher teacher = widget.teacher ??
                      Teacher(
                        id: store.newId('t'),
                        name: _name.text.trim(),
                      );
                  teacher
                    ..name = _name.text.trim()
                    ..subject = _subject.text.trim()
                    ..email = _email.text.trim()
                    ..phone = _phone.text.trim()
                    ..classIds = _classIds.toList();
                  store.upsertTeacher(teacher);

                  final bool hasAccount = store.users.any((AppUser u) =>
                      u.role == Role.teacher && u.linkedId == teacher.id);
                  if (!hasAccount && teacher.email.isNotEmpty) {
                    store.users.add(AppUser(
                      id: store.newId('u'),
                      name: teacher.name,
                      email: teacher.email,
                      password: 'teacher123',
                      role: Role.teacher,
                      linkedId: teacher.id,
                    ));
                    store.upsertTeacher(teacher);
                  }
                  AppSnack.show(context, 'Teacher saved');
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.check),
                label: const Text('Save teacher'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ClassesScreen extends StatelessWidget {
  const ClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Classes')),
      floatingActionButton: store.isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(context, store, null),
              icon: const Icon(Icons.add),
              label: const Text('Add class'),
            )
          : null,
      body: store.classes.isEmpty
          ? const EmptyState(
              icon: Icons.class_outlined,
              title: 'No classes yet',
              message: 'Create a class to start adding students.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              itemCount: store.classes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (BuildContext context, int i) {
                final ClassRoom c = store.classes[i];
                final List<Student> roster = store.studentsIn(c.id);
                final Teacher? ct = store.teacherById(c.classTeacherId);
                return AppCard(
                  onTap: store.isAdmin
                      ? () => _openForm(context, store, c)
                      : null,
                  child: Row(
                    children: <Widget>[
                      Avatar(name: c.title, color: const Color(0xFF00796B)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(c.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 14.5)),
                            const SizedBox(height: 2),
                            Text(
                              '${roster.length} students · room ${c.room.isEmpty ? "-" : c.room}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              ct == null
                                  ? 'No class teacher'
                                  : 'Class teacher: ${ct.name}',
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
    );
  }

  Future<void> _openForm(
      BuildContext context, AppStore store, ClassRoom? room) async {
    final TextEditingController name =
        TextEditingController(text: room?.name ?? '');
    final TextEditingController section =
        TextEditingController(text: room?.section ?? 'A');
    final TextEditingController roomNo =
        TextEditingController(text: room?.room ?? '');
    String teacherId = room?.classTeacherId ?? '';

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
                  Text(room == null ? 'New class' : 'Edit class',
                      style: Theme.of(ctx2)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Class name'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: section,
                          decoration: const InputDecoration(labelText: 'Section'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: roomNo,
                          decoration: const InputDecoration(labelText: 'Room'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PickerField<Teacher>(
                    label: 'Class teacher',
                    value: store.teachers
                            .where((Teacher t) => t.id == teacherId)
                            .isEmpty
                        ? null
                        : store.teachers
                            .firstWhere((Teacher t) => t.id == teacherId),
                    options: store.teachers,
                    labelOf: (Teacher t) => t.name,
                    hint: 'Not assigned',
                    onChanged: (Teacher t) => setSheet(() => teacherId = t.id),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        if (name.text.trim().isEmpty) return;
                        final ClassRoom target = room ??
                            ClassRoom(
                              id: store.newId('c'),
                              name: name.text.trim(),
                              section: section.text.trim(),
                            );
                        target
                          ..name = name.text.trim()
                          ..section = section.text.trim()
                          ..room = roomNo.text.trim()
                          ..classTeacherId = teacherId;
                        store.upsertClass(target);
                        Navigator.of(ctx2).pop();
                        AppSnack.show(context, 'Class saved');
                      },
                      child: const Text('Save class'),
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
