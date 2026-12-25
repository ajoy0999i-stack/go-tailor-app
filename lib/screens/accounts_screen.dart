import 'package:material_ui/material_ui.dart';
import '../core/bangla_utils.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import 'measurement_book_screen.dart';
import 'settings_screen.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  Future<void> _editNextChallanNo() async {
    final ctrl = TextEditingController(text: widget.store.nextChallanNo.toString());
    final res = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('পরবর্তী চালান নম্বর'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'নতুন শুরুর নম্বর',
            prefixText: '#',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () {
              final v = parseBnDouble(ctrl.text)?.toInt();
              if (v == null || v < 1) return;
              Navigator.of(ctx).pop(v);
            },
            child: const Text('সেভ করুন'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (res != null && mounted) {
      await widget.store.updateNextChallanNo(res);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'পরবর্তী চালান নম্বর #${toBnDigits(res.toString())} সেট হয়েছে।',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = widget.store;
    final settings = store.settings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('হিসাব ও তথ্য'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'সেটিংস',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(store: store),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Shop profile card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(settings.shopName, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          '${settings.ownerName} • ${settings.address}',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (settings.phone.isNotEmpty)
                          Text(
                            settings.phone,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Financial Summary Grid
          Text('ব্যবসার সারসংক্ষেপ', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'মোট বিক্রি / বিল',
                  value: formatTaka(store.totalRevenue),
                  color: AppColors.primary,
                  bg: AppColors.primarySoft,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  label: 'মোট আদায়',
                  value: formatTaka(store.totalCollected),
                  color: AppColors.green,
                  bg: AppColors.greenSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'মোট বকেয়া',
                  value: formatTaka(store.totalDue),
                  color: AppColors.red,
                  bg: AppColors.redSoft,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  label: 'মোট চালান',
                  value: toBnDigits(store.orders.length.toString()),
                  color: AppColors.textPrimary,
                  bg: AppColors.surfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Tailoring vs Retail breakdown
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ক্যাটাগরি অনুযায়ী আয়', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.content_cut_rounded,
                    iconColor: AppColors.primary,
                    label: 'সেলাই সার্ভিস',
                    value: formatTaka(store.totalTailoringRevenue),
                  ),
                  const Divider(height: 18),
                  _InfoRow(
                    icon: Icons.checkroom_rounded,
                    iconColor: AppColors.green,
                    label: 'কাপড় ও রেডিমেড বিক্রি',
                    value: formatTaka(store.totalRetailRevenue),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Status breakdown
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('অর্ডার স্ট্যাটাস', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniPill(
                          label: OrderStatus.pending.labelBn,
                          count: store.countByStatus(OrderStatus.pending),
                          color: AppColors.yellowDark,
                          bg: AppColors.yellowSoft,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MiniPill(
                          label: OrderStatus.ready.labelBn,
                          count: store.countByStatus(OrderStatus.ready),
                          color: AppColors.primary,
                          bg: AppColors.primarySoft,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MiniPill(
                          label: OrderStatus.delivered.labelBn,
                          count: store.countByStatus(OrderStatus.delivered),
                          color: AppColors.green,
                          bg: AppColors.greenSoft,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Next Challan Number Editor
          Card(
            child: ListTile(
              onTap: _editNextChallanNo,
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.tag_rounded, color: AppColors.primary),
              ),
              title: Text(
                'পরবর্তী চালান নম্বর',
                style: theme.textTheme.titleSmall,
              ),
              subtitle: Text(
                'ট্যাপ করে শুরু করার নম্বর পরিবর্তন করুন',
                style: theme.textTheme.bodySmall,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '#${toBnDigits(store.nextChallanNo.toString())}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Saved measurements shortcut
          Card(
            child: ListTile(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MeasurementBookScreen(store: store),
                  ),
                );
              },
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.greenSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.straighten_rounded, color: AppColors.green),
              ),
              title: Text('সংরক্ষিত মাপ খাতা', style: theme.textTheme.titleSmall),
              subtitle: Text(
                'মোট ${toBnDigits(store.customers.length.toString())} জন কাস্টমারের মাপ',
                style: theme.textTheme.bodySmall,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ),
          const SizedBox(height: 10),

          // Settings shortcut
          Card(
            child: ListTile(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SettingsScreen(store: store),
                  ),
                );
              },
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.settings_outlined, color: AppColors.textPrimary),
              ),
              title: Text('সেটিংস ও ব্যাকআপ', style: theme.textTheme.titleSmall),
              subtitle: Text(
                'দোকানের তথ্য, মাস্টার রেট লিস্ট ও ডাটা রিস্টোর',
                style: theme.textTheme.bodySmall,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  final String label;
  final String value;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color.withValues(alpha: 0.9),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
        Text(value, style: theme.textTheme.titleMedium),
      ],
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({
    required this.label,
    required this.count,
    required this.color,
    required this.bg,
  });

  final String label;
  final int count;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            toBnDigits(count.toString()),
            style: theme.textTheme.titleLarge?.copyWith(color: color),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
