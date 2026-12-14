import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'store.dart';
import 'theme.dart';

/// Makes the [AppStore] available to every screen and rebuilds dependents when
/// the store notifies.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
      : super(notifier: store);

  static AppStore of(BuildContext context) {
    final StoreScope? scope =
        context.dependOnInheritedWidgetOfExactType<StoreScope>();
    assert(scope != null, 'StoreScope was not found above this widget');
    return scope!.notifier!;
  }
}

class SmsApp extends StatelessWidget {
  const SmsApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: store,
      child: MaterialApp(
        title: kAppName,
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: ThemeMode.light,
        home: const RootGate(),
      ),
    );
  }
}

class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStore store = StoreScope.of(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: store.currentUser == null
          ? const LoginScreen(key: ValueKey<String>('login'))
          : const HomeShell(key: ValueKey<String>('home')),
    );
  }
}
