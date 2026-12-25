import 'package:material_ui/material_ui.dart';
import '../core/bangla_utils.dart';
import '../core/defaults.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../widgets/common_widgets.dart';
import 'checkout_screen.dart';

class NewOrderScreen extends StatefulWidget {
  const NewOrderScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final Map<String, OrderItem> _cart = {};
  final TextEditingController _urgentFeeController = TextEditingController();
  final List<OrderItem> _customItems = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _urgentFeeController.dispose();
    super.dispose();
  }

  double _qtyOf(String presetId) => _cart[presetId]?.quantity ?? 0.0;

  void _setQuantity(CatalogItem item, double nextQty) {
    setState(() {
      if (nextQty <= 0) {
        _cart.remove(item.id);
      } else {
        _cart[item.id] = OrderItem(
          presetId: item.id,
          title: item.title,
          category: item.category,
          unitPrice: item.unitPrice,
          quantity: double.parse(nextQty.toStringAsFixed(1)),
          unitLabel: item.unitLabel,
          step: item.step,
        );
      }
    });
  }

  Future<void> _editItemPrice(CatalogItem item) async {
    final updatedPrice = await showQuickPriceEditDialog(
      context,
      title: item.title,
      currentPrice: item.unitPrice,
      unitLabel: item.unitLabel,
    );
    if (updatedPrice == null || !mounted) return;
    await widget.store.updateCatalogItemPrice(item.id, updatedPrice);
    if (_cart.containsKey(item.id)) {
      setState(() {
        _cart[item.id] = _cart[item.id]!.copyWith(unitPrice: updatedPrice);
      });
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${item.title} এর নতুন দাম ${formatTaka(updatedPrice)} সেভ হয়েছে',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _showAddCustomItemDialog({required String category}) async {
    final titleCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final unitCtrl = TextEditingController(
      text: category == 'retail' ? 'টি' : 'টি',
    );

    final added = await showDialog<OrderItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          category == 'tailoring'
              ? 'অন্যান্য আইটেম বা চার্জ'
              : 'কাস্টম কাপড় / আইটেম যোগ করুন',
          style: Theme.of(ctx).textTheme.titleMedium,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'বিবরণ / নাম',
                  hintText: category == 'tailoring'
                      ? 'যেমন: লেস লাগানো / অল্টারেশন'
                      : 'যেমন: ওড়না / শাড়ি ফলস',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: priceCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'দর (৳)',
                        suffixText: '৳',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'পরিমাণ'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: unitCtrl,
                decoration: const InputDecoration(
                  labelText: 'একক (টি / গজ / সেট)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () {
              final title = titleCtrl.text.trim();
              final price = parseBnDouble(priceCtrl.text) ?? 0;
              final qty = parseBnDouble(qtyCtrl.text) ?? 1;
              if (title.isEmpty || price <= 0 || qty <= 0) return;
              Navigator.of(ctx).pop(
                OrderItem(
                  presetId: 'custom_${DateTime.now().microsecondsSinceEpoch}',
                  title: title,
                  category: category,
                  unitPrice: price,
                  quantity: qty,
                  unitLabel: unitCtrl.text.trim().isEmpty
                      ? 'টি'
                      : unitCtrl.text.trim(),
                  step: unitCtrl.text.trim() == 'গজ' ? 0.5 : 1.0,
                ),
              );
            },
            child: const Text('যোগ করুন'),
          ),
        ],
      ),
    );

    titleCtrl.dispose();
    priceCtrl.dispose();
    qtyCtrl.dispose();
    unitCtrl.dispose();

    if (added != null && mounted) {
      setState(() => _customItems.add(added));
    }
  }

  List<OrderItem> _buildAllSelectedItems() {
    final items = <OrderItem>[..._cart.values, ..._customItems];
    final urgent = parseBnDouble(_urgentFeeController.text) ?? 0;
    if (urgent > 0) {
      items.add(
        OrderItem(
          presetId: 'urgent_fee',
          title: 'জরুরী ফি',
          category: 'tailoring',
          unitPrice: urgent,
          quantity: 1,
          unitLabel: 'চার্জ',
        ),
      );
    }
    return items;
  }

  double get _totalAmount =>
      _buildAllSelectedItems().fold<double>(0.0, (s, i) => s + i.lineTotal);

  int get _itemCount => _buildAllSelectedItems().length;

  void _proceedToCheckout() {
    final items = _buildAllSelectedItems();
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('অন্তত একটি আইটেম বা কাপড় নির্বাচন করুন।'),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(
          store: widget.store,
          initialItems: items,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final total = _totalAmount;
        final count = _itemCount;

        return Scaffold(
          appBar: AppBar(
            title: const Text('নতুন অর্ডার ও কাপড়'),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: AppColors.primary,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              labelStyle: theme.textTheme.titleSmall,
              tabs: const [
                Tab(text: 'সেলাই সার্ভিস'),
                Tab(text: 'কাপড় ও বিক্রি'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildTailoringTab(theme),
              _buildRetailTab(theme),
            ],
          ),
          bottomNavigationBar: Container(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.of(context).padding.bottom + 12,
            ),
            decoration: BoxDecoration(
              color: AppColors.background,
              border: const Border(top: BorderSide(color: AppColors.divider)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'মোট (${toBnDigits(count.toString())} আইটেম)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        formatTaka(total),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: _proceedToCheckout,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  child: const Text('মাপ ও কাস্টমার →'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTailoringTab(ThemeData theme) {
    final store = widget.store;
    final groups = [
      'salwar_kamiz',
      'blouse',
      'petticoat_skirt',
      'formal_burka',
    ];
    final customTailoring =
        _customItems.where((i) => i.category == 'tailoring').toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _TapToEditTipBanner(),
        const SizedBox(height: 12),
        for (final gId in groups) ...[
          _buildGroupSection(
            theme: theme,
            title: kCatalogGroupTitles[gId] ?? gId,
            items: store.itemsForGroup(gId),
            isYardageSection: false,
          ),
          const SizedBox(height: 14),
        ],
        // Any extra custom tailoring groups added by user in Master Rate List
        ..._extraGroupsForCategory('tailoring', groups).map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildGroupSection(
              theme: theme,
              title: entry.key,
              items: entry.value,
              isYardageSection: false,
            ),
          ),
        ),

        // Dedicated Urgent Fee Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.yellowSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        color: AppColors.yellowDark,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('জরুরী ফি (Urgent Fee)', style: theme.textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _urgentFeeController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'যেমন: ১০০ বা ২০০',
                    suffixText: '৳',
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [0, 50, 100, 150, 200].map((v) {
                    return ActionChip(
                      label: Text(v == 0 ? 'বাদ দিন' : '+${toBnDigits(v.toString())}৳'),
                      onPressed: () {
                        setState(() {
                          _urgentFeeController.text = v == 0 ? '' : v.toString();
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Custom extra items
        OutlinedButton.icon(
          onPressed: () => _showAddCustomItemDialog(category: 'tailoring'),
          icon: const Icon(Icons.add_rounded),
          label: const Text('+ অন্যান্য আইটেম বা চার্জ'),
        ),
        if (customTailoring.isNotEmpty) ...[
          const SizedBox(height: 10),
          ...customTailoring.map(_buildCustomItemRow),
        ],
      ],
    );
  }

  Widget _buildRetailTab(ThemeData theme) {
    final store = widget.store;
    final yardage = store.itemsForGroup('yardage_fabric');
    final readyRetail = store.itemsForGroup('ready_retail');
    final customRetail =
        _customItems.where((i) => i.category == 'retail').toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _TapToEditTipBanner(),
        const SizedBox(height: 12),
        _buildGroupSection(
          theme: theme,
          title: kCatalogGroupTitles['yardage_fabric']!,
          items: yardage,
          isYardageSection: true,
        ),
        const SizedBox(height: 14),
        _buildGroupSection(
          theme: theme,
          title: kCatalogGroupTitles['ready_retail']!,
          items: readyRetail,
          isYardageSection: false,
        ),
        const SizedBox(height: 14),
        ..._extraGroupsForCategory('retail', ['yardage_fabric', 'ready_retail'])
            .map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildGroupSection(
              theme: theme,
              title: entry.key,
              items: entry.value,
              isYardageSection: false,
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: () => _showAddCustomItemDialog(category: 'retail'),
          icon: const Icon(Icons.add_rounded),
          label: const Text('+ কাস্টম কাপড় বা আইটেম যোগ করুন'),
        ),
        if (customRetail.isNotEmpty) ...[
          const SizedBox(height: 10),
          ...customRetail.map(_buildCustomItemRow),
        ],
      ],
    );
  }

  List<MapEntry<String, List<CatalogItem>>> _extraGroupsForCategory(
    String category,
    List<String> knownGroupIds,
  ) {
    final map = <String, List<CatalogItem>>{};
    for (final item in widget.store.itemsForCategory(category)) {
      if (!knownGroupIds.contains(item.groupId)) {
        map.putIfAbsent(item.groupTitle, () => []).add(item);
      }
    }
    return map.entries.toList();
  }

  Widget _buildGroupSection({
    required ThemeData theme,
    required String title,
    required List<CatalogItem> items,
    required bool isYardageSection,
  }) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.primary,
            ),
          ),
        ),
        ...items.map((item) {
          final qty = _qtyOf(item.id);
          final selected = qty > 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              color: selected ? AppColors.primarySoft.withValues(alpha: 0.45) : AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.5)
                      : AppColors.divider,
                  width: selected ? 1.3 : 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.title, style: theme.textTheme.titleSmall),
                              const SizedBox(height: 5),
                              PriceBadgeButton(
                                price: item.unitPrice,
                                unitLabel: item.unitLabel,
                                onTap: () => _editItemPrice(item),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _QtyStepper(
                          qty: qty,
                          unitLabel: item.unitLabel,
                          onMinus: qty <= 0
                              ? null
                              : () => _setQuantity(item, qty - item.step),
                          onPlus: () => _setQuantity(item, qty + item.step),
                        ),
                      ],
                    ),
                    if (isYardageSection || item.isYardage) ...[
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: kYardageQuickChips.map((g) {
                            final active = (qty - g).abs() < 0.01;
                            final label = g == 5.0
                                ? '${formatQty(g)} গজ'
                                : formatQty(g);
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: InkWell(
                                onTap: () => _setQuantity(item, active ? 0 : g),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? AppColors.primary
                                        : AppColors.background,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: active
                                          ? AppColors.primary
                                          : AppColors.border,
                                    ),
                                  ),
                                  child: Text(
                                    label,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: active
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                    if (selected) ...[
                      const SizedBox(height: 6),
                      Text(
                        'মোট: ${formatTaka(item.unitPrice * qty)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCustomItemRow(OrderItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        color: AppColors.primarySoft.withValues(alpha: 0.45),
        child: ListTile(
          title: Text(item.title),
          subtitle: Text(
            '${formatQty(item.quantity)} ${item.unitLabel} × ${formatTaka(item.unitPrice)} = ${formatTaka(item.lineTotal)}',
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
            onPressed: () {
              setState(() {
                _customItems.removeWhere((i) => i.presetId == item.presetId);
              });
            },
          ),
        ),
      ),
    );
  }
}

class _TapToEditTipBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.touch_app_rounded, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'যেকোনো দামের ব্যাজে ট্যাপ করলে তাৎক্ষণিক দাম পরিবর্তন ও সেভ করা যাবে।',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({
    required this.qty,
    required this.unitLabel,
    required this.onMinus,
    required this.onPlus,
  });

  final double qty;
  final String unitLabel;
  final VoidCallback? onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (qty <= 0) {
      return FilledButton.tonalIcon(
        onPressed: onPlus,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.border),
          minimumSize: const Size(0, 38),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('যোগ'),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: onMinus,
            icon: const Icon(Icons.remove_rounded, size: 18),
            color: AppColors.red,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              formatQty(qty),
              style: theme.textTheme.titleSmall?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            onPressed: onPlus,
            icon: const Icon(Icons.add_rounded, size: 18),
            color: AppColors.primary,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
          ),
        ],
      ),
    );
  }
}
