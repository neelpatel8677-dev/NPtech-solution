import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  String _classId = '';
  late DateTime _date;
  final Map<String, bool> _status = <String, bool>{};
  bool _initialised = false;

  @override
  void initState() {
    super.initState();
    _date = DateTime.now();
  }

  void _sync(AppStore store) {
    _status
      ..clear()
      ..addAll(store.attendanceMap(_classId, ymd(_date)));
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime.now(),
      helpText: 'Attendance date',
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _initialised = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final List<ClassRoom> classList = store.visibleClasses;

    if (classList.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Attendance')),
        body: const EmptyState(
          icon: Icons.class_outlined,
          title: 'No classes assigned',
          message: 'Ask the admin to assign classes to your account.',
        ),
      );
    }

    if (_classId.isEmpty || !classList.any((ClassRoom c) => c.id == _classId)) {
      _classId = classList.first.id;
      _initialised = false;
    }
    if (!_initialised) {
      _sync(store);
      _initialised = true;
    }

    final List<Student> roster = store.studentsIn(_classId);
    final int present = roster
        .where((Student s) => _status[s.id] ?? true)
        .length;
    final int absent = roster.length - present;
    final String dateKey = ymd(_date);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Pick date',
            icon: const Icon(Icons.calendar_month),
            onPressed: _pickDate,
          ),
        ],
      ),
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
                          onSelected: (_) => setState(() {
                            _classId = c.id;
                            _initialised = false;
                          }),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.today,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          prettyDate(dateKey),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.expand_more,
                            size: 18,
                            color: Theme.of(context).colorScheme.outline),
                      ],
                    ),
                  ),
                ),
                StatusPill(
                    text: '$present present', color: const Color(0xFF12805C)),
                const SizedBox(width: 6),
                StatusPill(text: '$absent absent', color: const Color(0xFFC62828)),
              ],
            ),
          ),
          Expanded(
            child: roster.isEmpty
                ? const EmptyState(
                    icon: Icons.groups_outlined,
                    title: 'No students in this class',
                    message: 'Add students to start marking attendance.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: roster.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (BuildContext context, int i) {
                      final Student s = roster[i];
                      final bool isPresent = _status[s.id] ?? true;
                      return AppCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        child: Row(
                          children: <Widget>[
                            Avatar(name: s.name, size: 38),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(s.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5)),
                                  Text(
                                    'Roll ${s.rollNo.isEmpty ? "-" : s.rollNo} · ${s.admissionNo}',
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
                            SegmentedButton<bool>(
                              showSelectedIcon: false,
                              style: const ButtonStyle(
                                visualDensity: VisualDensity.compact,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              segments: const <ButtonSegment<bool>>[
                                ButtonSegment<bool>(
                                    value: true, label: Text('P')),
                                ButtonSegment<bool>(
                                    value: false, label: Text('A')),
                              ],
                              selected: <bool>{isPresent},
                              onSelectionChanged: (Set<bool> v) =>
                                  setState(() => _status[s.id] = v.first),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          store.saveAttendance(_classId, dateKey, _status);
          AppSnack.show(context,
              'Attendance saved · ${store.className(_classId)} · ${prettyDate(dateKey)}');
        },
        icon: const Icon(Icons.save_outlined),
        label: const Text('Save attendance'),
      ),
    );
  }
}
