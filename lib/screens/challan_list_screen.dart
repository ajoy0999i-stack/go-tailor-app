import 'package:material_ui/material_ui.dart';
import '../core/bangla_utils.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../widgets/common_widgets.dart';
import 'new_order_screen.dart';
import 'order_detail_screen.dart';
import 'settings_screen.dart';

class ChallanListScreen extends StatefulWidget {
  const ChallanListScreen({
    super.key,
    required this.store,
    this.externalQuery,
    this.externalFilter,
    this.externalSignal = 0,
  });

  final AppStore store;
  final String? externalQuery;
  final String? externalFilter;
  final int externalSignal;

  @override
  State<ChallanListScreen> createState() => _ChallanListScreenState();
}

class _ChallanListScreenState extends State<ChallanListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _activeFilter = 'all';

  @override
  void initState() {
    super.initState();
    _applyExternal();
  }

  @override
  void didUpdateWidget(covariant ChallanListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalSignal != widget.externalSignal) {
      _applyExternal();
    }
  }

  void _applyExternal() {
    if (widget.externalQuery != null) {
      _searchController.text = widget.externalQuery!;
    }
    if (widget.externalFilter != null && widget.externalFilter!.isNotEmpty) {
      _activeFilter = widget.externalFilter!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openVoiceSearch() async {
    final spoken = await showVoiceInputSheet(
      context,
      title: 'চালান খুঁজুন',
      hint: 'কাস্টমারের নাম, ফোন বা চালান নম্বর বলুন',
    );
    if (spoken != null && mounted) {
      setState(() => _searchController.text = spoken);
    }
  }

  List<OrderRecord> _filteredOrders() {
    final rawQuery = _searchController.text.trim();
    final lowerQuery = rawQuery.toLowerCase();
    final digitQuery = normalizePhone(rawQuery);
    final bnDigitsConverted = toEnDigits(rawQuery).replaceAll('#', '').trim();

    return widget.store.orders.where((order) {
      // Filter chip check
      final matchesFilter = switch (_activeFilter) {
        'today_delivery' => order.isTodayDelivery,
        'pending' => order.status == OrderStatus.pending,
        'ready' => order.status == OrderStatus.ready,
        'due' => order.hasDue,
        _ => true,
      };
      if (!matchesFilter) return false;

      if (rawQuery.isEmpty) return true;
      final nameMatch = order.customerName.toLowerCase().contains(lowerQuery);
      final phoneMatch = digitQuery.isNotEmpty &&
          (order.normalizedPhone.contains(digitQuery) ||
              order.customerPhone.toLowerCase().contains(lowerQuery));
      final challanMatch = bnDigitsConverted.isNotEmpty &&
          order.challanNo.toString().contains(bnDigitsConverted);
      return nameMatch || phoneMatch || challanMatch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final orders = _filteredOrders();

    final filters = [
      ('all', 'সব চালান'),
      ('today_delivery', 'আজ ডেলিভারি'),
      ('pending', 'চলমান'),
      ('ready', 'রেডি'),
      ('due', 'বকেয়া'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('চালান তালিকা'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'নতুন চালান',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => NewOrderScreen(store: widget.store),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'সেটিংস',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(store: widget.store),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: PillSearchBar(
              controller: _searchController,
              hintText: 'ফোন, নাম বা চালান নং...',
              onChanged: (_) => setState(() {}),
              onVoiceTap: _openVoiceSearch,
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final (code, label) = filters[idx];
                final selected = _activeFilter == code;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) => setState(() => _activeFilter = code),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: orders.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.search_off_rounded,
                            size: 48,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'কোনো চালান পাওয়া যায়নি',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'সার্চ টেক্সট বা ফিল্টার পরিবর্তন করে আবার দেখুন।',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final order = orders[idx];
                      return OrderCardTile(
                        order: order,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => OrderDetailScreen(
                                store: widget.store,
                                orderId: order.id!,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
