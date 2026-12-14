import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_mgmt/app.dart';
import 'package:student_mgmt/models.dart';
import 'package:student_mgmt/store.dart';

Future<AppStore> freshStore() async {
  final AppStore store = AppStore(persist: false);
  await store.load();
  return store;
}

void main() {
  group('seed data', () {
    test('demo school is created', () async {
      final AppStore store = await freshStore();
      expect(store.students.length, 12);
      expect(store.classes.length, 3);
      expect(store.teachers.length, 4);
      expect(store.exams.isNotEmpty, isTrue);
      expect(store.fees.isNotEmpty, isTrue);
      expect(store.attendance.isNotEmpty, isTrue);
      expect(store.users.length, 17);
    });
  });

  group('authentication', () {
    test('admin, teacher and student can sign in', () async {
      final AppStore store = await freshStore();
      expect(await store.signIn('admin@sms.edu', 'admin123'), isTrue);
      expect(store.isAdmin, isTrue);
      store.signOut();

      expect(await store.signIn('priya@sms.edu', 'teacher123'), isTrue);
      expect(store.isTeacher, isTrue);
      expect(store.visibleClasses.length, 3);
      store.signOut();

      expect(
          await store.signIn('aarav.patel@student.sms.edu', 'student123'), isTrue);
      expect(store.isStudentUser, isTrue);
      expect(store.selfStudent?.name, 'Aarav Patel');
    });

    test('wrong password is rejected', () async {
      final AppStore store = await freshStore();
      expect(await store.signIn('admin@sms.edu', 'nope'), isFalse);
      expect(store.currentUser, isNull);
    });
  });

  group('students', () {
    test('add, edit and delete a student', () async {
      final AppStore store = await freshStore();
      final Student s = Student(
        id: store.newId('s'),
        admissionNo: 'SMS-TEST-1',
        name: 'Test Student',
        classId: 'c3',
        rollNo: '99',
      );
      store.upsertStudent(s);
      expect(store.students.length, 13);
      expect(store.searchStudents('test').single.id, s.id);

      s.name = 'Renamed Student';
      store.upsertStudent(s);
      expect(store.studentById(s.id)?.name, 'Renamed Student');

      store.deleteStudent(s.id);
      expect(store.students.length, 12);
      expect(store.studentById(s.id), isNull);
    });
  });

  group('attendance', () {
    test('saving marks updates percentage', () async {
      final AppStore store = await freshStore();
      final String date = '2026-12-14';
      final List<Student> roster = store.studentsIn('c3');
      final Map<String, bool> status = <String, bool>{};
      for (final Student s in roster) {
        status[s.id] = false;
      }
      status[roster.first.id] = true;
      store.saveAttendance('c3', date, status);

      expect(store.attendanceMap('c3', date)[roster.first.id], isTrue);
      expect(store.attendanceMap('c3', date)[roster[1].id], isFalse);
      expect(store.attendancePercent(roster.first.id), greaterThan(0));
    });
  });

  group('marks', () {
    test('report card totals and grades', () async {
      final AppStore store = await freshStore();
      final Exam exam = store.exams.firstWhere((Exam e) => e.id == 'e1');
      final Student student = store.studentsIn(exam.classId).first;

      for (final String subject in exam.subjects) {
        store.setMark(exam.id, student.id, subject, 100);
      }
      final ReportCard card = store.reportCard(exam.id, student.id);
      expect(card.results.length, exam.subjects.length);
      expect(card.total, 400);
      expect(card.percentage, 100);
      expect(card.grade, 'A+');
      expect(store.rankInExam(exam.id, student.id), 1);
    });
  });

  group('fees', () {
    test('recording a payment reduces the due amount', () async {
      final AppStore store = await freshStore();
      final FeeRecord fee =
          store.fees.firstWhere((FeeRecord f) => f.paid == 0 && f.amount == 18000);
      expect(fee.due, 18000);
      store.recordPayment(fee.id, 6000, 'UPI');
      expect(fee.paid, 6000);
      expect(fee.due, 12000);
      expect(fee.status, 'Partial');
      store.recordPayment(fee.id, 12000, 'Cash');
      expect(fee.due, 0);
      expect(fee.status, 'Paid');
    });
  });

  group('backup', () {
    test('export and import round trip', () async {
      final AppStore store = await freshStore();
      store.upsertStudent(Student(
        id: 's-export',
        admissionNo: 'X-1',
        name: 'Exported Student',
        classId: 'c1',
      ));
      final String json = store.exportJson();

      final AppStore other = await freshStore();
      expect(other.importJson(json), isTrue);
      expect(other.students.length, 13);
      expect(other.studentById('s-export')?.name, 'Exported Student');
      expect(other.importJson('not json'), isFalse);
    });
  });

  group('app shell', () {
    testWidgets('admin signs in and lands on the dashboard', (
      WidgetTester tester,
    ) async {
      final AppStore store = await freshStore();
      await tester.pumpWidget(SmsApp(store: store));
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsWidgets);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('ADMINISTRATOR'), findsOneWidget);
      expect(find.text('Students'), findsWidgets);
      expect(find.text('Attendance'), findsWidgets);
    });

    testWidgets('student sees their own attendance and fees tabs', (
      WidgetTester tester,
    ) async {
      final AppStore store = await freshStore();
      await store.signIn('aarav.patel@student.sms.edu', 'student123');
      await tester.pumpWidget(SmsApp(store: store));
      await tester.pumpAndSettle();

      expect(find.text('STUDENT / PARENT'), findsOneWidget);
      expect(find.text('Fees due'), findsWidgets);

      await tester.tap(find.text('Marks').last);
      await tester.pumpAndSettle();
      expect(find.text('My results'), findsOneWidget);
    });

    testWidgets('admin can open the student list', (WidgetTester tester) async {
      final AppStore store = await freshStore();
      await store.signIn('admin@sms.edu', 'admin123');
      await tester.pumpWidget(SmsApp(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Students').last);
      await tester.pumpAndSettle();

      expect(find.text('Aarav Patel'), findsOneWidget);
      expect(find.text('12 students'), findsOneWidget);
    });
  });
}
