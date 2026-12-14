import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'models.dart';
import 'utils.dart';

/// Single source of truth for the app.
///
/// All records live in memory and are written to a JSON document in the
/// application documents directory after every change, so the app works
/// fully offline. Set [persist] to false for tests.
class AppStore extends ChangeNotifier {
  AppStore({this.persist = true});

  final bool persist;

  bool loaded = false;
  String? storageError;
  String? storagePath;

  AppUser? currentUser;

  List<AppUser> users = <AppUser>[];
  List<ClassRoom> classes = <ClassRoom>[];
  List<Student> students = <Student>[];
  List<Teacher> teachers = <Teacher>[];
  List<AttendanceRecord> attendance = <AttendanceRecord>[];
  List<Exam> exams = <Exam>[];
  List<Mark> marks = <Mark>[];
  List<FeeRecord> fees = <FeeRecord>[];
  List<TimetableSlot> slots = <TimetableSlot>[];

  int _idCounter = 0;

  // -------------------------------------------------------------------------
  // Role helpers
  // -------------------------------------------------------------------------

  Role? get role => currentUser?.role;

  bool get isAdmin => currentUser?.role == Role.admin;

  bool get isTeacher => currentUser?.role == Role.teacher;

  bool get isStudentUser => currentUser?.role == Role.student;

  bool get canEditRecords => isAdmin || isTeacher;

  /// Classes the signed in teacher is assigned to (all classes for admins).
  List<ClassRoom> get visibleClasses {
    if (isTeacher) {
      final Teacher? t = teacherById(currentUser?.linkedId ?? '');
      if (t != null && t.classIds.isNotEmpty) {
        final List<ClassRoom> list =
            classes.where((ClassRoom c) => t.classIds.contains(c.id)).toList();
        if (list.isNotEmpty) return list;
      }
      return classes;
    }
    return classes;
  }

  /// The student record of the signed in student / parent account.
  Student? get selfStudent =>
      isStudentUser ? studentById(currentUser?.linkedId ?? '') : null;

  // -------------------------------------------------------------------------
  // Lookups
  // -------------------------------------------------------------------------

  String newId(String prefix) {
    _idCounter++;
    return '$prefix${DateTime.now().millisecondsSinceEpoch}$_idCounter';
  }

  ClassRoom? classById(String? id) {
    if (id == null) return null;
    for (final ClassRoom c in classes) {
      if (c.id == id) return c;
    }
    return null;
  }

  String className(String? id) {
    final ClassRoom? c = classById(id);
    return c == null ? 'No class' : c.title;
  }

  Student? studentById(String id) {
    for (final Student s in students) {
      if (s.id == id) return s;
    }
    return null;
  }

  Teacher? teacherById(String id) {
    for (final Teacher t in teachers) {
      if (t.id == id) return t;
    }
    return null;
  }

  Exam? examById(String id) {
    for (final Exam e in exams) {
      if (e.id == id) return e;
    }
    return null;
  }

  FeeRecord? feeById(String id) {
    for (final FeeRecord f in fees) {
      if (f.id == id) return f;
    }
    return null;
  }

  List<Student> studentsIn(String classId) {
    final List<Student> list =
        students.where((Student s) => s.classId == classId).toList();
    list.sort((Student a, Student b) => a.name.compareTo(b.name));
    return list;
  }

  List<Student> get activeStudents =>
      students.where((Student s) => s.status != 'Inactive').toList();

  List<Student> searchStudents(String query, {String classId = ''}) {
    final String q = query.trim().toLowerCase();
    return activeStudents.where((Student s) {
      final bool matchClass = classId.isEmpty || s.classId == classId;
      if (!matchClass) return false;
      if (q.isEmpty) return true;
      return s.name.toLowerCase().contains(q) ||
          s.admissionNo.toLowerCase().contains(q) ||
          s.rollNo.toLowerCase().contains(q) ||
          s.guardianName.toLowerCase().contains(q) ||
          s.guardianPhone.contains(q);
    }).toList()
      ..sort((Student a, Student b) => a.name.compareTo(b.name));
  }

  // -------------------------------------------------------------------------
  // Auth
  // -------------------------------------------------------------------------

  Future<bool> signIn(String email, String password) async {
    final String e = email.trim().toLowerCase();
    for (final AppUser u in users) {
      if (u.email.toLowerCase() == e && u.password == password) {
        currentUser = u;
        notifyListeners();
        return true;
      }
    }
    return false;
  }

  void signOut() {
    currentUser = null;
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Students / teachers / classes
  // -------------------------------------------------------------------------

  void upsertStudent(Student student) {
    final int i = students.indexWhere((Student s) => s.id == student.id);
    if (i >= 0) {
      students[i] = student;
    } else {
      students.add(student);
    }
    _changed();
  }

  void deleteStudent(String id) {
    students.removeWhere((Student s) => s.id == id);
    attendance.removeWhere((AttendanceRecord a) => a.studentId == id);
    marks.removeWhere((Mark m) => m.studentId == id);
    fees.removeWhere((FeeRecord f) => f.studentId == id);
    users.removeWhere((AppUser u) => u.linkedId == id && u.role == Role.student);
    _changed();
  }

  void upsertTeacher(Teacher teacher) {
    final int i = teachers.indexWhere((Teacher t) => t.id == teacher.id);
    if (i >= 0) {
      teachers[i] = teacher;
    } else {
      teachers.add(teacher);
    }
    _changed();
  }

  void deleteTeacher(String id) {
    teachers.removeWhere((Teacher t) => t.id == id);
    _changed();
  }

  void upsertClass(ClassRoom room) {
    final int i = classes.indexWhere((ClassRoom c) => c.id == room.id);
    if (i >= 0) {
      classes[i] = room;
    } else {
      classes.add(room);
    }
    _changed();
  }

  void deleteClass(String id) {
    classes.removeWhere((ClassRoom c) => c.id == id);
    _changed();
  }

  // -------------------------------------------------------------------------
  // Attendance
  // -------------------------------------------------------------------------

  Map<String, bool> attendanceMap(String classId, String date) {
    final Map<String, bool> map = <String, bool>{};
    for (final AttendanceRecord a in attendance) {
      if (a.date == date) map[a.studentId] = a.present;
    }
    for (final Student s in studentsIn(classId)) {
      map.putIfAbsent(s.id, () => true);
    }
    return map;
  }

  void saveAttendance(String classId, String date, Map<String, bool> status) {
    status.forEach((String studentId, bool present) {
      final int i = attendance.indexWhere((AttendanceRecord a) =>
          a.studentId == studentId && a.date == date);
      if (i >= 0) {
        attendance[i].present = present;
        attendance[i].classId = classId;
      } else {
        attendance.add(AttendanceRecord(
          id: newId('att'),
          studentId: studentId,
          date: date,
          present: present,
          classId: classId,
        ));
      }
    });
    _changed();
  }

  List<AttendanceRecord> attendanceOf(String studentId) {
    final List<AttendanceRecord> list = attendance
        .where((AttendanceRecord a) => a.studentId == studentId)
        .toList();
    list.sort((AttendanceRecord a, AttendanceRecord b) => b.date.compareTo(a.date));
    return list;
  }

  double attendancePercent(String studentId) {
    final List<AttendanceRecord> list = attendanceOf(studentId);
    if (list.isEmpty) return 0;
    final int present = list.where((AttendanceRecord a) => a.present).length;
    return (present / list.length) * 100;
  }

  /// Present percentage for one class on one date.
  double classAttendancePercent(String classId, String date) {
    final Map<String, bool> map = attendanceMap(classId, date);
    if (map.isEmpty) return 0;
    final int present = map.values.where((bool v) => v).length;
    return (present / map.length) * 100;
  }

  /// Attendance percentage of the whole school on one date.
  double schoolAttendancePercent(String date) {
    final List<AttendanceRecord> list =
        attendance.where((AttendanceRecord a) => a.date == date).toList();
    if (list.isEmpty) return 0;
    final int present = list.where((AttendanceRecord a) => a.present).length;
    return (present / list.length) * 100;
  }

  // -------------------------------------------------------------------------
  // Exams and marks
  // -------------------------------------------------------------------------

  List<Exam> examsFor(String classId) {
    final List<Exam> list =
        exams.where((Exam e) => e.classId == classId).toList();
    list.sort((Exam a, Exam b) => b.date.compareTo(a.date));
    return list;
  }

  void upsertExam(Exam exam) {
    final int i = exams.indexWhere((Exam e) => e.id == exam.id);
    if (i >= 0) {
      exams[i] = exam;
    } else {
      exams.add(exam);
    }
    _changed();
  }

  void deleteExam(String id) {
    exams.removeWhere((Exam e) => e.id == id);
    marks.removeWhere((Mark m) => m.examId == id);
    _changed();
  }

  double? markOf(String examId, String studentId, String subject) {
    for (final Mark m in marks) {
      if (m.examId == examId && m.studentId == studentId && m.subject == subject) {
        return m.obtained;
      }
    }
    return null;
  }

  void setMark(String examId, String studentId, String subject, double value) {
    final int i = marks.indexWhere((Mark m) =>
        m.examId == examId && m.studentId == studentId && m.subject == subject);
    if (i >= 0) {
      marks[i].obtained = value;
    } else {
      marks.add(Mark(
        examId: examId,
        studentId: studentId,
        subject: subject,
        obtained: value,
      ));
    }
    _changed();
  }

  ReportCard reportCard(String examId, String studentId) {
    final Exam? exam = examById(examId);
    final Student? student = studentById(studentId);
    final List<SubjectResult> results = <SubjectResult>[];
    if (exam != null) {
      for (final String subject in exam.subjects) {
        final double? value = markOf(examId, studentId, subject);
        results.add(SubjectResult(
          subject: subject,
          obtained: value ?? 0,
          max: exam.maxMarks,
        ));
      }
    }
    return ReportCard(
      examId: examId,
      examName: exam?.name ?? 'Exam',
      examDate: exam?.date ?? '',
      studentName: student?.name ?? '',
      className: className(student?.classId),
      results: results,
    );
  }

  /// Class rank of a student in an exam (1 based).
  int rankInExam(String examId, String studentId) {
    final Exam? exam = examById(examId);
    if (exam == null) return 0;
    final List<double> totals = <double>[];
    for (final Student s in studentsIn(exam.classId)) {
      totals.add(reportCard(examId, s.id).total);
    }
    totals.sort((double a, double b) => b.compareTo(a));
    final double mine = reportCard(examId, studentId).total;
    return totals.indexOf(mine) + 1;
  }

  // -------------------------------------------------------------------------
  // Fees
  // -------------------------------------------------------------------------

  List<FeeRecord> feesOf(String studentId) {
    final List<FeeRecord> list =
        fees.where((FeeRecord f) => f.studentId == studentId).toList();
    list.sort((FeeRecord a, FeeRecord b) => a.dueDate.compareTo(b.dueDate));
    return list;
  }

  void upsertFee(FeeRecord fee) {
    final int i = fees.indexWhere((FeeRecord f) => f.id == fee.id);
    if (i >= 0) {
      fees[i] = fee;
    } else {
      fees.add(fee);
    }
    _changed();
  }

  void deleteFee(String id) {
    fees.removeWhere((FeeRecord f) => f.id == id);
    _changed();
  }

  void recordPayment(String feeId, double amount, String method) {
    final FeeRecord? f = feeById(feeId);
    if (f == null || amount <= 0) return;
    f.paid = (f.paid + amount).clamp(0, f.amount).toDouble();
    f.method = method;
    f.paidOn = ymd(DateTime.now());
    _changed();
  }

  double get feesCollected =>
      fees.fold<double>(0, (double a, FeeRecord f) => a + f.paid);

  double get feesDue => fees.fold<double>(0, (double a, FeeRecord f) => a + f.due);

  double get feesBilled =>
      fees.fold<double>(0, (double a, FeeRecord f) => a + f.amount);

  // -------------------------------------------------------------------------
  // Timetable
  // -------------------------------------------------------------------------

  List<TimetableSlot> slotsFor(String classId, int day) {
    final List<TimetableSlot> list = slots
        .where((TimetableSlot s) => s.classId == classId && s.day == day)
        .toList();
    list.sort((TimetableSlot a, TimetableSlot b) => a.period.compareTo(b.period));
    return list;
  }

  void upsertSlot(TimetableSlot slot) {
    final int i = slots.indexWhere((TimetableSlot s) => s.id == slot.id);
    if (i >= 0) {
      slots[i] = slot;
    } else {
      slots.add(slot);
    }
    _changed();
  }

  void deleteSlot(String id) {
    slots.removeWhere((TimetableSlot s) => s.id == id);
    _changed();
  }

  // -------------------------------------------------------------------------
  // Persistence
  // -------------------------------------------------------------------------

  Map<String, dynamic> toJson() => <String, dynamic>{
        'version': 1,
        'users': users.map((AppUser e) => e.toJson()).toList(),
        'classes': classes.map((ClassRoom e) => e.toJson()).toList(),
        'students': students.map((Student e) => e.toJson()).toList(),
        'teachers': teachers.map((Teacher e) => e.toJson()).toList(),
        'attendance': attendance.map((AttendanceRecord e) => e.toJson()).toList(),
        'exams': exams.map((Exam e) => e.toJson()).toList(),
        'marks': marks.map((Mark e) => e.toJson()).toList(),
        'fees': fees.map((FeeRecord e) => e.toJson()).toList(),
        'slots': slots.map((TimetableSlot e) => e.toJson()).toList(),
      };

  void _applyJson(Map<String, dynamic> j) {
    users = _list(j['users'], AppUser.fromJson);
    classes = _list(j['classes'], ClassRoom.fromJson);
    students = _list(j['students'], Student.fromJson);
    teachers = _list(j['teachers'], Teacher.fromJson);
    attendance = _list(j['attendance'], AttendanceRecord.fromJson);
    exams = _list(j['exams'], Exam.fromJson);
    marks = _list(j['marks'], Mark.fromJson);
    fees = _list(j['fees'], FeeRecord.fromJson);
    slots = _list(j['slots'], TimetableSlot.fromJson);
  }

  List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) build) {
    if (raw is! List) return <T>[];
    final List<T> out = <T>[];
    for (final dynamic item in raw) {
      if (item is Map) {
        out.add(build(asMap(item)));
      }
    }
    return out;
  }

  Future<File> _dataFile() async {
    final Directory dir = await getApplicationDocumentsDirectory();
    storagePath = '${dir.path}/student_mgmt_data.json';
    return File(storagePath!);
  }

  Future<void> load() async {
    if (!persist) {
      _seed();
      loaded = true;
      notifyListeners();
      return;
    }
    try {
      final File file = await _dataFile();
      if (await file.exists()) {
        final String text = await file.readAsString();
        if (text.trim().isNotEmpty) {
          final dynamic decoded = jsonDecode(text);
          _applyJson(asMap(decoded));
          if (students.isNotEmpty || classes.isNotEmpty) {
            loaded = true;
            notifyListeners();
            return;
          }
        }
      }
      _seed();
      loaded = true;
      await save();
    } catch (e) {
      storageError = e.toString();
      if (!loaded) {
        _seed();
        loaded = true;
      }
    }
    notifyListeners();
  }

  Future<void> save() async {
    if (!persist) return;
    try {
      final File file = await _dataFile();
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(toJson()),
          flush: true);
      storageError = null;
    } catch (e) {
      storageError = e.toString();
    }
  }

  void _changed() {
    notifyListeners();
    unawaited(save());
  }

  String exportJson() =>
      const JsonEncoder.withIndent('  ').convert(toJson());

  bool importJson(String text) {
    try {
      final dynamic decoded = jsonDecode(text);
      _applyJson(asMap(decoded));
      if (students.isEmpty && classes.isEmpty) return false;
      _changed();
      return true;
    } catch (_) {
      return false;
    }
  }

  void resetDemoData() {
    _seed();
    _changed();
  }

  // -------------------------------------------------------------------------
  // Demo data
  // -------------------------------------------------------------------------

  void _seed() {
    final Random rnd = Random(7);
    _idCounter = 0;
    users = <AppUser>[];
    classes = <ClassRoom>[
      ClassRoom(id: 'c1', name: 'Class 6', section: 'A', room: 'R-101'),
      ClassRoom(id: 'c2', name: 'Class 7', section: 'A', room: 'R-102'),
      ClassRoom(id: 'c3', name: 'Class 8', section: 'A', room: 'R-201'),
    ];

    teachers = <Teacher>[
      Teacher(
        id: 't1',
        name: 'Priya Sharma',
        subject: 'Mathematics',
        email: 'priya@sms.edu',
        phone: '9820011223',
        classIds: <String>['c1', 'c2', 'c3'],
      ),
      Teacher(
        id: 't2',
        name: 'Rakesh Verma',
        subject: 'Science',
        email: 'rakesh@sms.edu',
        phone: '9820011224',
        classIds: <String>['c2', 'c3'],
      ),
      Teacher(
        id: 't3',
        name: 'Anita Desai',
        subject: 'English',
        email: 'anita@sms.edu',
        phone: '9820011225',
        classIds: <String>['c1', 'c2', 'c3'],
      ),
      Teacher(
        id: 't4',
        name: 'Suresh Iyer',
        subject: 'Social Science',
        email: 'suresh@sms.edu',
        phone: '9820011226',
        classIds: <String>['c3'],
      ),
    ];
    classes[0].classTeacherId = 't1';
    classes[1].classTeacherId = 't2';
    classes[2].classTeacherId = 't3';

    final List<List<String>> roster = <List<String>>[
      <String>['c3', 'Aarav Patel', 'Male', 'Ramesh Patel'],
      <String>['c3', 'Diya Sharma', 'Female', 'Vikram Sharma'],
      <String>['c3', 'Vivaan Reddy', 'Male', 'Anil Reddy'],
      <String>['c3', 'Ananya Nair', 'Female', 'Suresh Nair'],
      <String>['c3', 'Kabir Singh', 'Male', 'Jaspreet Singh'],
      <String>['c3', 'Meera Joshi', 'Female', 'Prakash Joshi'],
      <String>['c2', 'Rohan Gupta', 'Male', 'Manoj Gupta'],
      <String>['c2', 'Isha Mehta', 'Female', 'Nilesh Mehta'],
      <String>['c2', 'Aditya Rao', 'Male', 'Srinivas Rao'],
      <String>['c2', 'Sara Khan', 'Female', 'Imran Khan'],
      <String>['c1', 'Arjun Menon', 'Male', 'Deepak Menon'],
      <String>['c1', 'Riya Verma', 'Female', 'Sanjay Verma'],
    ];

    students = <Student>[];
    users = <AppUser>[
      AppUser(
        id: 'u-admin',
        name: 'Neel Patel',
        email: 'admin@sms.edu',
        password: 'admin123',
        role: Role.admin,
      ),
    ];

    for (int i = 0; i < roster.length; i++) {
      final List<String> row = roster[i];
      final String id = 's${i + 1}';
      final String admission = 'SMS-2026-${(i + 1).toString().padLeft(3, '0')}';
      final String name = row[1];
      final String email =
          '${name.toLowerCase().replaceAll(' ', '.')}@student.sms.edu';
      students.add(Student(
        id: id,
        admissionNo: admission,
        name: name,
        classId: row[0],
        rollNo: (i + 1).toString().padLeft(2, '0'),
        gender: row[2],
        dob: '${2012 + (i % 3)}-0${(i % 9) + 1}-1${i % 9}',
        guardianName: row[3],
        guardianPhone: '98${(20000000 + i * 137).toString().substring(0, 8)}',
        email: email,
        address: '${12 + i}, Shanti Nagar, Ahmedabad',
      ));
      users.add(AppUser(
        id: 'u$id',
        name: name,
        email: email,
        password: 'student123',
        role: Role.student,
        linkedId: id,
      ));
    }

    for (final Teacher t in teachers) {
      users.add(AppUser(
        id: 'u${t.id}',
        name: t.name,
        email: t.email,
        password: 'teacher123',
        role: Role.teacher,
        linkedId: t.id,
      ));
    }

    // Exams and marks.
    exams = <Exam>[
      Exam(
        id: 'e1',
        name: 'Unit Test 1',
        classId: 'c3',
        date: '2026-08-20',
        maxMarks: 100,
        subjects: <String>['Mathematics', 'Science', 'English', 'Social Science'],
      ),
      Exam(
        id: 'e2',
        name: 'Mid Term',
        classId: 'c3',
        date: '2026-10-05',
        maxMarks: 100,
        subjects: <String>['Mathematics', 'Science', 'English', 'Social Science'],
      ),
      Exam(
        id: 'e3',
        name: 'Unit Test 1',
        classId: 'c2',
        date: '2026-08-22',
        maxMarks: 50,
        subjects: <String>['Mathematics', 'Science', 'English'],
      ),
    ];

    marks = <Mark>[];
    for (final Exam exam in exams) {
      final List<Student> list = studentsIn(exam.classId);
      for (int si = 0; si < list.length; si++) {
        for (int sj = 0; sj < exam.subjects.length; sj++) {
          final double base = 55 + ((si * 7 + sj * 11) % 40);
          double score = base + rnd.nextInt(6) - 2;
          if (score > exam.maxMarks) score = exam.maxMarks;
          if (score < 12) score = 12;
          marks.add(Mark(
            examId: exam.id,
            studentId: list[si].id,
            subject: exam.subjects[sj],
            obtained: score,
          ));
        }
      }
    }

    // Fees.
    fees = <FeeRecord>[];
    for (int i = 0; i < students.length; i++) {
      final Student s = students[i];
      final int pattern = i % 4;
      fees.add(FeeRecord(
        id: 'f${i}a',
        studentId: s.id,
        title: 'Term 1 Tuition',
        amount: 18000,
        paid: 18000,
        dueDate: '2026-07-15',
        paidOn: '2026-07-10',
        method: 'UPI',
      ));
      fees.add(FeeRecord(
        id: 'f${i}b',
        studentId: s.id,
        title: 'Term 2 Tuition',
        amount: 18000,
        paid: pattern == 0 ? 18000 : (pattern == 1 ? 9000 : 0),
        dueDate: '2026-11-15',
        paidOn: pattern == 2 ? '' : '2026-11-08',
        method: pattern == 2 ? '' : 'UPI',
      ));
      fees.add(FeeRecord(
        id: 'f${i}c',
        studentId: s.id,
        title: 'Transport (Annual)',
        amount: 6000,
        paid: pattern == 3 ? 0 : 6000,
        dueDate: '2026-12-20',
        paidOn: pattern == 3 ? '' : '2026-06-30',
        method: pattern == 3 ? '' : 'Cash',
      ));
    }

    // Attendance for the last 14 days, Sundays closed.
    attendance = <AttendanceRecord>[];
    final DateTime today = DateTime.now();
    for (int back = 0; back < 14; back++) {
      final DateTime day = today.subtract(Duration(days: back));
      if (day.weekday == DateTime.sunday) continue;
      for (int i = 0; i < students.length; i++) {
        attendance.add(AttendanceRecord(
          id: 'a${ymd(day)}${students[i].id}',
          studentId: students[i].id,
          date: ymd(day),
          present: (i + back) % 11 != 0,
          classId: students[i].classId,
        ));
      }
    }

    // Timetable: 6 periods a day, Monday to Saturday.
    slots = <TimetableSlot>[];
    const List<String> rotation = <String>[
      'Mathematics',
      'English',
      'Science',
      'Social Science',
      'Hindi',
      'Computer Science',
      'Physical Education',
      'Art',
    ];
    for (final ClassRoom c in classes) {
      for (int day = 1; day <= 6; day++) {
        for (int period = 1; period <= 6; period++) {
          final String subject =
              rotation[(day * 2 + period + classes.indexOf(c)) % rotation.length];
          String teacherId = '';
          for (final Teacher t in teachers) {
            if (t.subject == subject && t.classIds.contains(c.id)) {
              teacherId = t.id;
              break;
            }
          }
          slots.add(TimetableSlot(
            id: 'slot-${c.id}-$day-$period',
            classId: c.id,
            day: day,
            period: period,
            subject: subject,
            teacherId: teacherId,
          ));
        }
      }
    }
  }
}
