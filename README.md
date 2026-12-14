# Student Management System

A cross-platform (Android + iOS) school management app built with Flutter. It covers the
day-to-day work of a school office and classroom in one offline-first app:

| Module | What it does |
| --- | --- |
| Students | Profiles, admission numbers, roll numbers, class/section, guardian contacts, search |
| Attendance | Daily marking per class, per-student history, class and school attendance percentages |
| Exams & marks | Create exams with subjects and max marks, enter marks per student, auto totals |
| Report cards | Subject-wise marks, percentage, grade, class rank and result status |
| Fees | Invoices, partial payments, paid/pending totals, UPI/cash/card/cheque methods |
| Timetable | Period-wise weekly grid per class, editable subject and teacher |
| Teachers & classes | Staff records, subject and class assignment, class teachers |
| Roles | Admin, Teacher and Student/Parent accounts with different permissions |
| Backup | One-tap JSON backup and restore, plus reset to demo data |

Everything is stored on the device (a JSON document in the app documents directory), so the
app works with no internet, no signup and no server.

## Demo accounts

The app ships with sample data (3 classes, 12 students, 4 teachers, exams, fees, timetable).

| Role | Email | Password |
| --- | --- | --- |
| Administrator | `admin@sms.edu` | `admin123` |
| Teacher | `priya@sms.edu` | `teacher123` |
| Student / Parent | `aarav.patel@student.sms.edu` | `student123` |

## Download the APK

Every push to `main` builds a release APK and attaches it to the
[Releases](../../releases/latest) page:

**https://github.com/neelpatel8677-dev/student-management-system/releases/latest**

1. Open the latest release on your Android phone.
2. Download `student-management-system-1.0.0.apk`.
3. Allow "Install unknown apps" for your browser when asked, then install.

The APK is signed with the Flutter debug keystore, which is fine for sideloading and testing.
For Play Store distribution, add your own signing keystore (see below).

## Run and build locally

```bash
flutter pub get
flutter analyze        # static analysis, must be clean
flutter test           # 11 unit + widget tests
flutter run            # debug on a connected device / emulator
flutter build apk --release      # Android APK
flutter build appbundle          # Android App Bundle for Play Store
flutter build ios --release      # iOS (needs macOS + Xcode)
```

Requirements: Flutter 3.50+ (Dart 3.14+), Android SDK for Android builds, Xcode for iOS.

### Release signing (optional)

1. Create a keystore: `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
2. Add `android/key.properties` with `storePassword`, `keyPassword`, `keyAlias`, `storeFile`.
3. Point `android/app/build.gradle.kts` at that keystore for the release build type.

## Project layout

```
lib/
  main.dart                  app entry point
  app.dart                   MaterialApp, StoreScope, login/home routing
  models.dart                Student, Teacher, ClassRoom, Exam, Mark, FeeRecord, TimetableSlot
  store.dart                 AppStore (ChangeNotifier): state, queries, JSON persistence, demo seed
  theme.dart                 brand colours and theme
  utils.dart                 date, currency and text helpers
  widgets.dart               shared cards, pills, pickers, empty states
  screens/
    login_screen.dart        role aware sign in with demo shortcuts
    home_shell.dart          bottom navigation per role
    dashboard_screen.dart    KPIs and quick actions per role
    students_screen.dart     student list, search, add/edit form
    student_detail.dart      profile / attendance / marks / fees tabs
    attendance_screen.dart   daily attendance marking
    exams_screen.dart        exams, marks entry
    report_card.dart         printable style report card
    fees_screen.dart         invoices, payments, collection summary
    timetable_screen.dart    weekly period grid
    teachers_screen.dart     teachers and classes management
    more_screen.dart         secondary navigation
    settings_screen.dart     backup, restore, reset, about
test/app_test.dart           unit + widget tests
.github/workflows/build-apk.yml   CI: analyze, test, build APK, publish release
```

## Architecture notes

- **State**: one `AppStore extends ChangeNotifier`, exposed through an `InheritedNotifier`
  (`StoreScope`). Screens read it with `StoreScope.of(context)` and rebuild on change.
- **Persistence**: `AppStore` serialises every collection to
  `<app documents>/student_mgmt_data.json` after each mutation, so restarts keep data.
- **Extending to a backend**: all reads/writes go through `AppStore` methods. Swapping the
  JSON file for Firebase or Supabase means replacing `load()`, `save()` and the mutation
  bodies — no screen changes.
- **Roles**: `Role.admin` (full access), `Role.teacher` (only assigned classes, attendance
  and marks), `Role.student` (read-only own attendance, results and fees).

## Licence

MIT
