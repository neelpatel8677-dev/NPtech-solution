import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../models.dart';
import '../store.dart';
import '../utils.dart';
import '../widgets.dart';
import 'student_detail.dart';

class FeesScreen extends StatefulWidget {
  const FeesScreen({super.key});

  @override
  State<FeesScreen> createState() => _FeesScreenState();
}

class _FeesScreenState extends State<FeesScreen> {
  String _filter = 'All';
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final String query = _search.text.trim().toLowerCase();

    final List<FeeRecord> list = store.fees.where((FeeRecord f) {
      final Student? s = store.studentById(f.studentId);
      if (s == null) return false;
      if (_filter != 'All' && f.status != _filter) return false;
      if (query.isEmpty) return true;
      return s.name.toLowerCase().contains(query) ||
          f.title.toLowerCase().contains(query) ||
          s.admissionNo.toLowerCase().contains(query);
    }).toList()
      ..sort((FeeRecord a, FeeRecord b) => a.dueDate.compareTo(b.dueDate));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fees'),
        actions: <Widget>[
          if (store.canEditRecords)
            IconButton(
              tooltip: 'New invoice',
              icon: const Icon(Icons.post_add),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const FeeFormScreen())),
            ),
        ],
      ),
      floatingActionButton: store.canEditRecords
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const FeeFormScreen())),
              icon: const Icon(Icons.add),
              label: const Text('New invoice'),
            )
          : null,
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Collection summary',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      _money('Billed', store.feesBilled, const Color(0xFF3A3A3A)),
                      _money('Collected', store.feesCollected, const Color(0xFF12805C)),
                      _money('Pending', store.feesDue, const Color(0xFFC62828)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: store.feesBilled == 0
                          ? 0
                          : (store.feesCollected / store.feesBilled).clamp(0, 1),
                      minHeight: 8,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search student or invoice',
                prefixIcon: Icon(Icons.search, size: 20),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              children: <String>['All', 'Unpaid', 'Partial', 'Paid']
                  .map((String f) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(f),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No invoices match',
                    message: 'Try another filter or create a new invoice.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext context, int i) {
                      final FeeRecord f = list[i];
                      final Student? s = store.studentById(f.studentId);
                      return AppCard(
                        onTap: s == null
                            ? null
                            : () => Navigator.of(context).push(MaterialPageRoute<void>(
                                  builder: (_) =>
                                      StudentDetailPage(studentId: s.id),
                                )),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    s?.name ?? 'Unknown student',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                                ),
                                StatusPill(
                                    text: f.status, color: feeStatusColor(f.status)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${f.title} · ${store.className(s?.classId)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: <Widget>[
                                Text(
                                  inr(f.amount),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                                const SizedBox(width: 8),
                                if (f.due > 0)
                                  Text(
                                    '${inr(f.due)} due',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFC62828)),
                                  )
                                else
                                  const Text(
                                    'Cleared',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF12805C)),
                                  ),
                                const Spacer(),
                                Text(
                                  'due ${prettyDate(f.dueDate)}',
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

  Widget _money(String label, double value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            inr(value),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w800, color: color),
          ),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Color(0xFF6B6B6B))),
        ],
      ),
    );
  }
}

class FeeFormScreen extends StatefulWidget {
  const FeeFormScreen({super.key});

  @override
  State<FeeFormScreen> createState() => _FeeFormScreenState();
}

class _FeeFormScreenState extends State<FeeFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _title =
      TextEditingController(text: 'Term 3 Tuition');
  final TextEditingController _amount = TextEditingController(text: '18000');
  final TextEditingController _due = TextEditingController(
      text: ymd(DateTime.now().add(const Duration(days: 30))));
  String _studentId = '';

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _due.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: parseYmd(_due.text),
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime(DateTime.now().year + 2),
    );
    if (picked != null) setState(() => _due.text = ymd(picked));
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final List<Student> roster = store.activeStudents;
    return Scaffold(
      appBar: AppBar(title: const Text('New fee invoice')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: <Widget>[
            PickerField<Student>(
              label: 'Student',
              value: roster.where((Student s) => s.id == _studentId).isEmpty
                  ? null
                  : roster.firstWhere((Student s) => s.id == _studentId),
              options: roster,
              labelOf: (Student s) =>
                  '${s.name} · ${store.className(s.classId)}',
              icon: Icons.person_outline,
              onChanged: (Student s) => setState(() => _studentId = s.id),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Invoice title'),
              validator: (String? v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixIcon: Icon(Icons.currency_rupee, size: 18),
              ),
              validator: (String? v) {
                final double? d = double.tryParse((v ?? '').trim());
                if (d == null || d <= 0) return 'Enter an amount';
                return null;
              },
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Due date',
                  suffixIcon: Icon(Icons.calendar_today, size: 18),
                ),
                child: Text(prettyDate(_due.text)),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: () {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  if (_studentId.isEmpty) {
                    AppSnack.show(context, 'Choose a student.', error: true);
                    return;
                  }
                  store.upsertFee(FeeRecord(
                    id: store.newId('f'),
                    studentId: _studentId,
                    title: _title.text.trim(),
                    amount: double.tryParse(_amount.text.trim()) ?? 0,
                    dueDate: _due.text,
                  ));
                  AppSnack.show(context, 'Invoice created');
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.check),
                label: const Text('Create invoice'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
