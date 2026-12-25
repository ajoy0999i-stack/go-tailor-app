import 'package:material_ui/material_ui.dart';
import 'core/theme.dart';
import 'screens/home_shell.dart';
import 'services/app_store.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(StorageService.instance);
  await store.loadAll();
  runApp(GoTailorApp(store: store));
}

class GoTailorApp extends StatelessWidget {
  const GoTailorApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'Go Tailor',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(largeFont: store.settings.largeFont),
          home: HomeShell(store: store),
        );
      },
    );
  }
}
