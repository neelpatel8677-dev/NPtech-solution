// Data models for the Student Management System.
//
// Every model is a plain mutable class with hand written JSON helpers so the
// app can be persisted as a single document without code generation.

String asString(dynamic v) => v == null ? '' : v.toString();

double asDouble(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse(asString(v)) ?? 0;
}

int asInt(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse(asString(v)) ?? 0;
}

List<String> asStringList(dynamic v) {
  if (v is List) {
    return v.map((dynamic e) => asString(e)).toList();
  }
  return <String>[];
}

Map<String, dynamic> asMap(dynamic v) {
  if (v is Map) {
    return v.map((dynamic k, dynamic val) => MapEntry(k.toString(), val));
  }
  return <String, dynamic>{};
}

// ---------------------------------------------------------------------------
// Users and roles
// ---------------------------------------------------------------------------

enum Role { admin, teacher, student }

Role roleFromName(String? name) {
  switch (name) {
    case 'teacher':
      return Role.teacher;
    case 'student':
      return Role.student;
    default:
      return Role.admin;
  }
}

String roleLabel(Role role) {
  switch (role) {
    case Role.admin:
      return 'Administrator';
    case Role.teacher:
      return 'Teacher';
    case Role.student:
      return 'Student / Parent';
  }
}

class AppUser {
  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.role,
    this.linkedId = '',
  });

  String id;
  String name;
  String email;
  String password;
  Role role;

  /// Student id or teacher id this account belongs to ('' for admins).
  String linkedId;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'email': email,
        'password': password,
        'role': role.name,
        'linkedId': linkedId,
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: asString(j['id']),
        name: asString(j['name']),
        email: asString(j['email']),
        password: asString(j['password']),
        role: roleFromName(asString(j['role'])),
        linkedId: asString(j['linkedId']),
      );
}

// ---------------------------------------------------------------------------
// Classes, students, teachers
// ---------------------------------------------------------------------------

class ClassRoom {
  ClassRoom({
    required this.id,
    required this.name,
    required this.section,
    this.room = '',
    this.classTeacherId = '',
  });

  String id;
  String name;
  String section;
  String room;
  String classTeacherId;

  String get title => section.isEmpty ? name : '$name - $section';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'section': section,
        'room': room,
        'classTeacherId': classTeacherId,
      };

  factory ClassRoom.fromJson(Map<String, dynamic> j) => ClassRoom(
        id: asString(j['id']),
        name: asString(j['name']),
        section: asString(j['section']),
        room: asString(j['room']),
        classTeacherId: asString(j['classTeacherId']),
      );
}

class Student {
  Student({
    required this.id,
    required this.admissionNo,
    required this.name,
    required this.classId,
    this.rollNo = '',
    this.gender = 'Male',
    this.dob = '',
    this.guardianName = '',
    this.guardianPhone = '',
    this.email = '',
    this.address = '',
    this.status = 'Active',
  });

  String id;
  String admissionNo;
  String name;
  String classId;
  String rollNo;
  String gender;
  String dob;
  String guardianName;
  String guardianPhone;
  String email;
  String address;
  String status;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'admissionNo': admissionNo,
        'name': name,
        'classId': classId,
        'rollNo': rollNo,
        'gender': gender,
        'dob': dob,
        'guardianName': guardianName,
        'guardianPhone': guardianPhone,
        'email': email,
        'address': address,
        'status': status,
      };

  factory Student.fromJson(Map<String, dynamic> j) => Student(
        id: asString(j['id']),
        admissionNo: asString(j['admissionNo']),
        name: asString(j['name']),
        classId: asString(j['classId']),
        rollNo: asString(j['rollNo']),
        gender: asString(j['gender']),
        dob: asString(j['dob']),
        guardianName: asString(j['guardianName']),
        guardianPhone: asString(j['guardianPhone']),
        email: asString(j['email']),
        address: asString(j['address']),
        status: asString(j['status']).isEmpty ? 'Active' : asString(j['status']),
      );
}

class Teacher {
  Teacher({
    required this.id,
    required this.name,
    this.subject = '',
    this.email = '',
    this.phone = '',
    List<String>? classIds,
  }) : classIds = classIds ?? <String>[];

  String id;
  String name;
  String subject;
  String email;
  String phone;
  List<String> classIds;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'subject': subject,
        'email': email,
        'phone': phone,
        'classIds': classIds,
      };

  factory Teacher.fromJson(Map<String, dynamic> j) => Teacher(
        id: asString(j['id']),
        name: asString(j['name']),
        subject: asString(j['subject']),
        email: asString(j['email']),
        phone: asString(j['phone']),
        classIds: asStringList(j['classIds']),
      );
}

// ---------------------------------------------------------------------------
// Attendance
// ---------------------------------------------------------------------------

class AttendanceRecord {
  AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.date,
    required this.present,
    this.classId = '',
    this.note = '',
  });

  String id;
  String studentId;
  String date; // yyyy-MM-dd
  bool present;
  String classId;
  String note;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'studentId': studentId,
        'date': date,
        'present': present,
        'classId': classId,
        'note': note,
      };

  factory AttendanceRecord.fromJson(Map<String, dynamic> j) => AttendanceRecord(
        id: asString(j['id']),
        studentId: asString(j['studentId']),
        date: asString(j['date']),
        present: j['present'] == true,
        classId: asString(j['classId']),
        note: asString(j['note']),
      );
}

// ---------------------------------------------------------------------------
// Exams, marks and report cards
// ---------------------------------------------------------------------------

class Exam {
  Exam({
    required this.id,
    required this.name,
    required this.classId,
    required this.date,
    this.maxMarks = 100,
    List<String>? subjects,
  }) : subjects = subjects ?? <String>[];

  String id;
  String name;
  String classId;
  String date;
  double maxMarks;
  List<String> subjects;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'classId': classId,
        'date': date,
        'maxMarks': maxMarks,
        'subjects': subjects,
      };

  factory Exam.fromJson(Map<String, dynamic> j) => Exam(
        id: asString(j['id']),
        name: asString(j['name']),
        classId: asString(j['classId']),
        date: asString(j['date']),
        maxMarks: asDouble(j['maxMarks']) == 0 ? 100 : asDouble(j['maxMarks']),
        subjects: asStringList(j['subjects']),
      );
}

class Mark {
  Mark({
    required this.examId,
    required this.studentId,
    required this.subject,
    required this.obtained,
  });

  String examId;
  String studentId;
  String subject;
  double obtained;

  String get id => '$examId|$studentId|$subject';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'examId': examId,
        'studentId': studentId,
        'subject': subject,
        'obtained': obtained,
      };

  factory Mark.fromJson(Map<String, dynamic> j) => Mark(
        examId: asString(j['examId']),
        studentId: asString(j['studentId']),
        subject: asString(j['subject']),
        obtained: asDouble(j['obtained']),
      );
}

String gradeFor(double percentage) {
  if (percentage >= 90) return 'A+';
  if (percentage >= 80) return 'A';
  if (percentage >= 70) return 'B+';
  if (percentage >= 60) return 'B';
  if (percentage >= 50) return 'C';
  if (percentage >= 40) return 'D';
  return 'F';
}

String remarkFor(double percentage) {
  if (percentage >= 90) return 'Outstanding';
  if (percentage >= 80) return 'Excellent';
  if (percentage >= 70) return 'Very good';
  if (percentage >= 60) return 'Good';
  if (percentage >= 50) return 'Average';
  if (percentage >= 40) return 'Needs work';
  return 'Fail';
}

class SubjectResult {
  SubjectResult({required this.subject, required this.obtained, required this.max});

  final String subject;
  final double obtained;
  final double max;

  bool get graded => max > 0;
}

class ReportCard {
  ReportCard({
    required this.examId,
    required this.examName,
    required this.examDate,
    required this.studentName,
    required this.className,
    required this.results,
  });

  final String examId;
  final String examName;
  final String examDate;
  final String studentName;
  final String className;
  final List<SubjectResult> results;

  double get total => results.fold<double>(0, (double a, SubjectResult r) => a + r.obtained);

  double get maxTotal => results.fold<double>(0, (double a, SubjectResult r) => a + r.max);

  double get percentage => maxTotal == 0 ? 0 : (total / maxTotal) * 100;

  String get grade => gradeFor(percentage);

  String get remark => remarkFor(percentage);
}

// ---------------------------------------------------------------------------
// Fees
// ---------------------------------------------------------------------------

class FeeRecord {
  FeeRecord({
    required this.id,
    required this.studentId,
    required this.title,
    required this.amount,
    this.paid = 0,
    this.dueDate = '',
    this.paidOn = '',
    this.method = '',
  });

  String id;
  String studentId;
  String title;
  double amount;
  double paid;
  String dueDate;
  String paidOn;
  String method;

  double get due => (amount - paid) < 0 ? 0 : amount - paid;

  String get status {
    if (due <= 0) return 'Paid';
    if (paid > 0) return 'Partial';
    return 'Unpaid';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'studentId': studentId,
        'title': title,
        'amount': amount,
        'paid': paid,
        'dueDate': dueDate,
        'paidOn': paidOn,
        'method': method,
      };

  factory FeeRecord.fromJson(Map<String, dynamic> j) => FeeRecord(
        id: asString(j['id']),
        studentId: asString(j['studentId']),
        title: asString(j['title']),
        amount: asDouble(j['amount']),
        paid: asDouble(j['paid']),
        dueDate: asString(j['dueDate']),
        paidOn: asString(j['paidOn']),
        method: asString(j['method']),
      );
}

// ---------------------------------------------------------------------------
// Timetable
// ---------------------------------------------------------------------------

class TimetableSlot {
  TimetableSlot({
    required this.id,
    required this.classId,
    required this.day,
    required this.period,
    required this.subject,
    this.teacherId = '',
  });

  String id;
  String classId;
  int day; // 1 = Monday ... 6 = Saturday
  int period; // 1 based
  String subject;
  String teacherId;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'classId': classId,
        'day': day,
        'period': period,
        'subject': subject,
        'teacherId': teacherId,
      };

  factory TimetableSlot.fromJson(Map<String, dynamic> j) => TimetableSlot(
        id: asString(j['id']),
        classId: asString(j['classId']),
        day: asInt(j['day']),
        period: asInt(j['period']),
        subject: asString(j['subject']),
        teacherId: asString(j['teacherId']),
      );
}

const List<String> kDayNames = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

const List<String> kSubjectChoices = <String>[
  'Mathematics',
  'Science',
  'English',
  'Social Science',
  'Hindi',
  'Computer Science',
  'Physical Education',
  'Art',
];
