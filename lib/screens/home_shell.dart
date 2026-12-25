import 'package:material_ui/material_ui.dart';
import '../services/app_store.dart';
import 'accounts_screen.dart';
import 'challan_list_screen.dart';
import 'home_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store});

  final AppStore store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  String? _challanQuery;
  String? _challanFilter;
  int _challanSignal = 0;

  void _openChallans({String? initialQuery, String? initialFilter}) {
    setState(() {
      _challanQuery = initialQuery;
      _challanFilter = initialFilter ?? 'all';
      _challanSignal++;
      _currentIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final pages = [
          HomeScreen(
            store: widget.store,
            onOpenChallans: _openChallans,
          ),
          ChallanListScreen(
            store: widget.store,
            externalQuery: _challanQuery,
            externalFilter: _challanFilter,
            externalSignal: _challanSignal,
          ),
          AccountsScreen(store: widget.store),
        ];

        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'হোম',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'চালান তালিকা',
              ),
              NavigationDestination(
                icon: Icon(Icons.analytics_outlined),
                selectedIcon: Icon(Icons.analytics_rounded),
                label: 'হিসাব ও তথ্য',
              ),
            ],
          ),
        );
      },
    );
  }
}
