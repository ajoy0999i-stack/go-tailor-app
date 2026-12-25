import 'package:material_ui/material_ui.dart';
import '../core/bangla_utils.dart';
import '../core/defaults.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../widgets/cash_memo_widget.dart';
import '../widgets/common_widgets.dart';

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({
    super.key,
    required this.store,
    required this.orderId,
  });

  final AppStore store;
  final int orderId;

  Future<void> _collectPayment(BuildContext context, OrderRecord order) async {
    final ctrl = TextEditingController(
      text: order.dueAmount % 1 == 0
          ? order.dueAmount.toInt().toString()
          : order.dueAmount.toStringAsFixed(1),
    );
    final amount = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('বকেয়া আদায়'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'বর্তমান বকেয়া: ${formatTaka(order.dueAmount)}',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    color: AppColors.red,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'আদায়ের পরিমাণ',
                suffixText: '৳',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () {
              final v = parseBnDouble(ctrl.text);
              if (v == null || v <= 0) return;
              Navigator.of(ctx).pop(v);
            },
            child: const Text('জমা করুন'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (amount != null && context.mounted) {
      await store.collectPayment(order, amount);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${formatTaka(amount)} জমা নেওয়া হয়েছে।')),
        );
      }
    }
  }

  Future<void> _deleteOrder(BuildContext context, OrderRecord order) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'চালান মুছবেন?',
      message:
          'চালান #${toBnDigits(order.challanNo.toString())} (${order.customerName}) স্থায়ীভাবে মুছে যাবে।',
      confirmLabel: 'মুছুন',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await store.deleteOrder(order);
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final order = store.orders.where((o) => o.id == orderId).firstOrNull;
        if (order == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('চালানের বিবরণ')),
            body: const Center(child: Text('চালানটি পাওয়া যায়নি।')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text('চালান #${toBnDigits(order.challanNo.toString())}'),
            actions: [
              IconButton(
                icon: const Icon(Icons.receipt_outlined),
                tooltip: 'ক্যাশ মেমো',
                onPressed: () => showCashMemoDialog(
                  context,
                  order: order,
                  settings: store.settings,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
                tooltip: 'মুছুন',
                onPressed: () => _deleteOrder(context, order),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // Customer & Status Header
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              order.customerName,
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                          StatusBadge(status: order.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (order.customerPhone.isNotEmpty)
                        Text(
                          'ফোন: ${order.customerPhone}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      const SizedBox(height: 4),
                      Text(
                        'অর্ডার: ${formatBnDate(order.orderDate)} • ডেলিভারি: ${formatBnDate(order.deliveryDate)}',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Text('অর্ডার স্ট্যাটাস পরিবর্তন', style: theme.textTheme.labelMedium),
                      const SizedBox(height: 8),
                      SegmentedButton<OrderStatus>(
                        segments: OrderStatus.values
                            .map(
                              (s) => ButtonSegment<OrderStatus>(
                                value: s,
                                label: Text(s.labelBn),
                              ),
                            )
                            .toList(),
                        selected: {order.status},
                        onSelectionChanged: (set) {
                          if (set.isNotEmpty) {
                            store.updateOrderStatus(order, set.first);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Payment Summary Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('মোট বিল', style: theme.textTheme.bodyLarge),
                          Text(
                            formatTaka(order.totalAmount),
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('অগ্রিম / জমা', style: theme.textTheme.bodyLarge),
                          Text(
                            formatTaka(order.advanceAmount),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.green,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            order.hasDue ? 'বকেয়া (Due)' : 'পরিশোধিত',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: order.hasDue ? AppColors.red : AppColors.green,
                            ),
                          ),
                          Text(
                            order.hasDue ? formatTaka(order.dueAmount) : '০ ৳',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: order.hasDue ? AppColors.red : AppColors.green,
                            ),
                          ),
                        ],
                      ),
                      if (order.hasDue) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.green,
                            ),
                            onPressed: () => _collectPayment(context, order),
                            icon: const Icon(Icons.payments_outlined),
                            label: const Text('বকেয়া টাকা জমা নিন'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Order Items Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('আইটেম তালিকা', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      ...order.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.title, style: theme.textTheme.titleSmall),
                                    Text(
                                      '${formatQty(item.quantity)} ${item.unitLabel} × ${formatTaka(item.unitPrice)}',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                formatTaka(item.lineTotal),
                                style: theme.textTheme.titleSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (order.note.trim().isNotEmpty) ...[
                        const Divider(height: 16),
                        Text(
                          'নোট: ${order.note}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Measurements Summary Card
              if (order.measurements.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('মাপের বিবরণ (ইঞ্চি)', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 10),
                        ...order.measurements.map((m) {
                          final def = getMeasurementCategoryDef(m.category);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  def.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                if (m.values.isNotEmpty)
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: m.values.entries.map((e) {
                                      final label = def.fields
                                          .where((f) => f.key == e.key)
                                          .map((f) => f.label)
                                          .firstOrNull;
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: Text(
                                          '${label ?? e.key}: ${formatInch(e.value)}"',
                                          style: theme.textTheme.bodySmall?.copyWith(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                if (m.styleTags.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'ডিজাইন: ${m.styleTags.join(', ')}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                                if (m.note.trim().isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'নোট: ${m.note}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => showCashMemoDialog(
                  context,
                  order: order,
                  settings: store.settings,
                ),
                icon: const Icon(Icons.share_rounded),
                label: const Text('ডিজিটাল ক্যাশ মেমো দেখুন ও শেয়ার করুন'),
              ),
            ],
          ),
        );
      },
    );
  }
}
