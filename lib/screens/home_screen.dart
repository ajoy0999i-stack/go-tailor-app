import 'package:material_ui/material_ui.dart';
import '../core/bangla_utils.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../widgets/common_widgets.dart';
import 'measurement_book_screen.dart';
import 'new_order_screen.dart';
import 'order_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.onOpenChallans,
  });

  final AppStore store;
  final void Function({String? initialQuery, String? initialFilter}) onOpenChallans;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openVoiceSearch() async {
    final spoken = await showVoiceInputSheet(
      context,
      title: 'চালান ভয়েস সার্চ',
      hint: 'নাম, মোবাইল নম্বর বা চালান নম্বর বলুন',
    );
    if (spoken != null && spoken.isNotEmpty && mounted) {
      _searchController.text = spoken;
      widget.onOpenChallans(initialQuery: spoken, initialFilter: 'all');
    }
  }

  void _openNewOrder() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewOrderScreen(store: widget.store),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(store: widget.store),
      ),
    );
  }

  void _openMeasurementBook() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MeasurementBookScreen(store: widget.store),
      ),
    );
  }

  void _openOrderDetail(OrderRecord order) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderDetailScreen(store: widget.store, orderId: order.id!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = widget.store;
    final settings = store.settings;
    final recentOrders = store.orders.take(5).toList();

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            sliver: SliverList.list(
              children: [
                // Shop Header
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.content_cut_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${settings.appTitle} • গো টেইলার',
                                  style: theme.textTheme.titleLarge,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            settings.shopName,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.settings_outlined),
                      tooltip: 'সেটিংস',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.divider),
                      ),
                      onPressed: _openSettings,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Date + Offline badge
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        formatBnDate(DateTime.now(), includeWeekday: true),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const OfflineBadge(),
                  ],
                ),
                const SizedBox(height: 14),

                // Floating Pill-Shaped Voice Search Bar
                PillSearchBar(
                  controller: _searchController,
                  hintText: 'ফোন, নাম বা চালান নং খুঁজুন...',
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (val) => widget.onOpenChallans(
                    initialQuery: val.trim(),
                    initialFilter: 'all',
                  ),
                  onVoiceTap: _openVoiceSearch,
                ),
                const SizedBox(height: 14),

                // Prominent "+ নতুন চালান তৈরি করুন" button
                FilledButton.icon(
                  onPressed: _openNewOrder,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 24),
                  label: Text(
                    '+ নতুন চালান তৈরি করুন',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 2x2 Summary Cards
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'আজকের অর্ডার',
                        value: toBnDigits(store.todayOrderCount.toString()),
                        icon: Icons.receipt_long_rounded,
                        iconColor: AppColors.primary,
                        iconBg: AppColors.primarySoft,
                        onTap: () => widget.onOpenChallans(initialFilter: 'all'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        title: 'আজকের ডেলিভারি',
                        value: toBnDigits(store.todayDeliveryCount.toString()),
                        icon: Icons.local_shipping_outlined,
                        iconColor: AppColors.yellowDark,
                        iconBg: AppColors.yellowSoft,
                        onTap: () => widget.onOpenChallans(initialFilter: 'today_delivery'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'মোট বকেয়া (Due)',
                        value: formatTaka(store.totalDue),
                        icon: Icons.account_balance_wallet_outlined,
                        iconColor: AppColors.red,
                        iconBg: AppColors.redSoft,
                        valueColor: store.totalDue > 0 ? AppColors.red : AppColors.textPrimary,
                        subtitle: 'ট্যাপ করে দেখুন',
                        onTap: () => widget.onOpenChallans(initialFilter: 'due'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        title: 'মোট আদায়',
                        value: formatTaka(store.totalCollected),
                        icon: Icons.check_circle_outline_rounded,
                        iconColor: AppColors.green,
                        iconBg: AppColors.greenSoft,
                        valueColor: AppColors.green,
                        onTap: () => widget.onOpenChallans(initialFilter: 'all'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Quick Actions Row
                Text('দ্রুত কাজ', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _QuickActionTile(
                        icon: Icons.search_rounded,
                        label: 'চালান খুঁজুন',
                        color: AppColors.primary,
                        bg: AppColors.primarySoft,
                        onTap: () => widget.onOpenChallans(initialFilter: 'all'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionTile(
                        icon: Icons.money_off_csred_outlined,
                        label: 'বকেয়া তালিকা',
                        color: AppColors.red,
                        bg: AppColors.redSoft,
                        onTap: () => widget.onOpenChallans(initialFilter: 'due'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionTile(
                        icon: Icons.straighten_rounded,
                        label: 'মাপ খাতা',
                        color: AppColors.green,
                        bg: AppColors.greenSoft,
                        onTap: _openMeasurementBook,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Recent Challans Preview
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'সাম্প্রতিক চালান',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (store.orders.isNotEmpty)
                      TextButton(
                        onPressed: () => widget.onOpenChallans(initialFilter: 'all'),
                        child: const Text('সব দেখুন'),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (recentOrders.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.receipt_long_outlined,
                            size: 44,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'এখনো কোনো চালান নেই',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'নতুন অর্ডার নিতে উপরের "+ নতুন চালান তৈরি করুন" বাটনে ট্যাপ করুন।',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...recentOrders.map(
                    (o) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OrderCardTile(
                        order: o,
                        onTap: () => _openOrderDetail(o),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.onTap,
    this.valueColor,
    this.subtitle,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback onTap;
  final Color? valueColor;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: iconColor, size: 19),
                  ),
                  const Spacer(),
                  if (subtitle != null)
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: AppColors.textMuted,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: valueColor ?? AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textPrimary,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
