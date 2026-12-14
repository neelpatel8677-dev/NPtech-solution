import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../store.dart';
import 'attendance_screen.dart';
import 'dashboard_screen.dart';
import 'exams_screen.dart';
import 'fees_screen.dart';
import 'more_screen.dart';
import 'student_detail.dart';
import 'students_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    final String selfId = store.selfStudent?.id ?? '';

    final List<Widget> pages = <Widget>[];
    final List<NavigationDestination> destinations = <NavigationDestination>[];

    if (store.isStudentUser) {
      pages.addAll(<Widget>[
        const DashboardPage(),
        StudentAttendanceView(studentId: selfId, asPage: true),
        StudentMarksView(studentId: selfId, asPage: true),
        StudentFeesView(studentId: selfId, asPage: true),
        const MoreScreen(),
      ]);
      destinations.addAll(const <NavigationDestination>[
        NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home'),
        NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Attendance'),
        NavigationDestination(
            icon: Icon(Icons.workspace_premium_outlined),
            selectedIcon: Icon(Icons.workspace_premium),
            label: 'Marks'),
        NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Fees'),
        NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'More'),
      ]);
    } else if (store.isTeacher) {
      pages.addAll(<Widget>[
        const DashboardPage(),
        const StudentsScreen(),
        const AttendanceScreen(),
        const ExamsScreen(),
        const MoreScreen(),
      ]);
      destinations.addAll(const <NavigationDestination>[
        NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home'),
        NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Students'),
        NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Attendance'),
        NavigationDestination(
            icon: Icon(Icons.workspace_premium_outlined),
            selectedIcon: Icon(Icons.workspace_premium),
            label: 'Exams'),
        NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'More'),
      ]);
    } else {
      pages.addAll(<Widget>[
        const DashboardPage(),
        const StudentsScreen(),
        const AttendanceScreen(),
        const FeesScreen(),
        const MoreScreen(),
      ]);
      destinations.addAll(const <NavigationDestination>[
        NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home'),
        NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Students'),
        NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Attendance'),
        NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Fees'),
        NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'More'),
      ]);
    }

    final int index = _index < pages.length ? _index : 0;

    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (int i) => setState(() => _index = i),
        destinations: destinations,
      ),
    );
  }
}
