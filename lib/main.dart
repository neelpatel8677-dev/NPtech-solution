import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppStore store = AppStore();
  await store.load();
  runApp(SmsApp(store: store));
}
