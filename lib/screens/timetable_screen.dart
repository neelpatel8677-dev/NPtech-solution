import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  String _classId = '';
  int _day = DateTime.now().weekday.clamp(1, 6);

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final List<ClassRoom> classList = store.visibleClasses;
    if (classList.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Timetable')),
        body: const EmptyState(
            icon: Icons.class_outlined, title: 'No classes available'),
      );
    }
    if (_classId.isEmpty || !classList.any((ClassRoom c) => c.id == _classId)) {
      _classId = classList.first.id;
    }
    final List<TimetableSlot> today = store.slotsFor(_classId, _day);

    return Scaffold(
      appBar: AppBar(title: const Text('Timetable')),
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
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              children: List<Widget>.generate(6, (int i) {
                final int day = i + 1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(kDayNames[i].substring(0, 3)),
                    selected: _day == day,
                    onSelected: (_) => setState(() => _day = day),
                  ),
                );
              }),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: <Widget>[
                SectionTitle(
                    '${store.className(_classId)} · ${kDayNames[_day - 1]}'),
                if (today.isEmpty)
                  const EmptyState(
                    icon: Icons.event_note,
                    title: 'No periods set',
                    message: 'Tap a period to add a subject.',
                  )
                else
                  ...today.map((TimetableSlot slot) {
                    final Teacher? t = store.teacherById(slot.teacherId);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        onTap: store.canEditRecords
                            ? () => _editSlot(context, store, slot)
                            : null,
                        child: Row(
                          children: <Widget>[
                            Container(
                              height: 38,
                              width: 38,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${slot.period}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(slot.subject,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14)),
                                  const SizedBox(height: 2),
                                  Text(
                                    t == null ? 'Teacher not assigned' : t.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            if (store.canEditRecords)
                              Icon(Icons.edit_outlined,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.outline),
                          ],
                        ),
                      ),
                    );
                  }),
                if (store.canEditRecords) ...<Widget>[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _addSlot(context, store),
                    icon: const Icon(Icons.add),
                    label: const Text('Add a period'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editSlot(
      BuildContext context, AppStore store, TimetableSlot slot) async {
    String subject = slot.subject;
    String teacherId = slot.teacherId;
    final bool? removed = await showModalBottomSheet<bool>(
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
                  Text('Period ${slot.period} · ${kDayNames[slot.day - 1]}',
                      style: Theme.of(ctx2)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  PickerField<String>(
                    label: 'Subject',
                    value: subject,
                    options: kSubjectChoices,
                    labelOf: (String s) => s,
                    onChanged: (String v) => setSheet(() => subject = v),
                  ),
                  const SizedBox(height: 12),
                  PickerField<Teacher>(
                    label: 'Teacher',
                    value: store.teachers
                            .where((Teacher t) => t.id == teacherId)
                            .isEmpty
                        ? null
                        : store.teachers
                            .firstWhere((Teacher t) => t.id == teacherId),
                    options: store.teachers,
                    labelOf: (Teacher t) => '${t.name} · ${t.subject}',
                    hint: 'Not assigned',
                    onChanged: (Teacher t) => setSheet(() => teacherId = t.id),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(ctx2).pop(true),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Remove'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            slot
                              ..subject = subject
                              ..teacherId = teacherId;
                            store.upsertSlot(slot);
                            Navigator.of(ctx2).pop(false);
                          },
                          child: const Text('Save'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (removed == true) {
      store.deleteSlot(slot.id);
      if (context.mounted) AppSnack.show(context, 'Period removed');
    }
  }

  Future<void> _addSlot(BuildContext context, AppStore store) async {
    final List<int> used =
        store.slotsFor(_classId, _day).map((TimetableSlot s) => s.period).toList();
    int period = 1;
    while (used.contains(period)) {
      period++;
    }
    String subject = kSubjectChoices.first;
    String teacherId = '';
    final bool? saved = await showModalBottomSheet<bool>(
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
                  Text('New period $period · ${kDayNames[_day - 1]}',
                      style: Theme.of(ctx2)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  PickerField<String>(
                    label: 'Subject',
                    value: subject,
                    options: kSubjectChoices,
                    labelOf: (String s) => s,
                    onChanged: (String v) => setSheet(() => subject = v),
                  ),
                  const SizedBox(height: 12),
                  PickerField<Teacher>(
                    label: 'Teacher',
                    value: null,
                    options: store.teachers,
                    labelOf: (Teacher t) => '${t.name} · ${t.subject}',
                    hint: 'Not assigned',
                    onChanged: (Teacher t) => setSheet(() => teacherId = t.id),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () => Navigator.of(ctx2).pop(true),
                      child: const Text('Add period'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (saved == true) {
      store.upsertSlot(TimetableSlot(
        id: store.newId('slot'),
        classId: _classId,
        day: _day,
        period: period,
        subject: subject,
        teacherId: teacherId,
      ));
      if (context.mounted) AppSnack.show(context, 'Period added');
    }
  }
}
