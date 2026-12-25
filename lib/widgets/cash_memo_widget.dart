import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/bangla_utils.dart';
import '../core/defaults.dart';
import '../core/theme.dart';
import '../models/models.dart';

/// Generates a clean shareable Bangla text Cash Memo.
String buildCashMemoText(OrderRecord order, ShopSettings settings) {
  final buf = StringBuffer();
  buf.writeln('══════════════════════');
  buf.writeln('${settings.shopName} (${settings.appTitle})');
  if (settings.address.isNotEmpty) buf.writeln(settings.address);
  if (settings.phone.isNotEmpty) buf.writeln('মোবাইল: ${settings.phone}');
  buf.writeln('══════════════════════');
  buf.writeln('চালান নং: #${toBnDigits(order.challanNo.toString())}');
  buf.writeln('তারিখ: ${formatBnDate(order.orderDate)}');
  buf.writeln('ডেলিভারি: ${formatBnDate(order.deliveryDate)}');
  buf.writeln('কাস্টমার: ${order.customerName}');
  if (order.customerPhone.isNotEmpty) {
    buf.writeln('ফোন: ${order.customerPhone}');
  }
  buf.writeln('স্ট্যাটাস: ${order.status.labelBn}');
  buf.writeln('----------------------');
  for (final item in order.items) {
    buf.writeln(
      '• ${item.title} — ${formatQty(item.quantity)} ${item.unitLabel} × ${formatTaka(item.unitPrice)} = ${formatTaka(item.lineTotal)}',
    );
  }
  buf.writeln('----------------------');
  buf.writeln('মোট বিল: ${formatTaka(order.totalAmount)}');
  buf.writeln('অগ্রিম / জমা: ${formatTaka(order.advanceAmount)}');
  buf.writeln(
    order.hasDue
        ? 'বকেয়া: ${formatTaka(order.dueAmount)}'
        : 'বকেয়া: ০ ৳ (সম্পূর্ণ পরিশোধিত)',
  );
  if (order.measurements.isNotEmpty) {
    buf.writeln('----------------------');
    buf.writeln('মাপের সারাংশ:');
    for (final m in order.measurements) {
      if (!m.hasAnyData) continue;
      final def = getMeasurementCategoryDef(m.category);
      final vals = m.values.entries
          .map((e) {
            final fieldLabel = def.fields
                .where((f) => f.key == e.key)
                .map((f) => f.label)
                .firstOrNull;
            return '${fieldLabel ?? e.key}: ${formatInch(e.value)}"';
          })
          .join(', ');
      buf.writeln('${def.title}: $vals');
      if (m.styleTags.isNotEmpty) {
        buf.writeln('ডিজাইন: ${m.styleTags.join(', ')}');
      }
      if (m.note.trim().isNotEmpty) {
        buf.writeln('নোট: ${m.note}');
      }
    }
  }
  if (order.note.trim().isNotEmpty) {
    buf.writeln('----------------------');
    buf.writeln('অর্ডার নোট: ${order.note}');
  }
  buf.writeln('══════════════════════');
  if (settings.memoFooter.trim().isNotEmpty) {
    buf.writeln(settings.memoFooter);
  }
  return buf.toString();
}

/// Visual Digital Cash Memo card suitable for screenshot/PNG sharing.
class DigitalCashMemoCard extends StatelessWidget {
  const DigitalCashMemoCard({
    super.key,
    required this.order,
    required this.settings,
  });

  final OrderRecord order;
  final ShopSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.content_cut_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      settings.shopName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      '${settings.address}${settings.phone.isNotEmpty ? ' • ${settings.phone}' : ''}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'চালান নং: #${toBnDigits(order.challanNo.toString())}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  'তারিখ: ${formatBnShortDate(order.orderDate)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Customer
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('কাস্টমার', style: theme.textTheme.bodySmall),
                    Text(
                      order.customerName,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (order.customerPhone.isNotEmpty)
                      Text(
                        order.customerPhone,
                        style: theme.textTheme.bodyMedium,
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('ডেলিভারি তারিখ', style: theme.textTheme.bodySmall),
                  Text(
                    formatBnDate(order.deliveryDate),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 24),
          // Items table header
          Row(
            children: [
              Expanded(
                flex: 5,
                child: Text(
                  'বিবরণ',
                  style: theme.textTheme.labelMedium,
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'পরিমাণ',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium,
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'টাকা',
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: theme.textTheme.bodyLarge),
                        Text(
                          '${formatTaka(item.unitPrice)} / ${item.unitLabel}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${formatQty(item.quantity)} ${item.unitLabel}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      formatTaka(item.lineTotal),
                      textAlign: TextAlign.end,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 22),
          // Totals
          _MemoSumRow(
            label: 'মোট বিল',
            value: formatTaka(order.totalAmount),
            bold: true,
          ),
          const SizedBox(height: 4),
          _MemoSumRow(
            label: 'অগ্রিম / জমা',
            value: formatTaka(order.advanceAmount),
            valueColor: AppColors.green,
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: order.hasDue ? AppColors.redSoft : AppColors.greenSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: _MemoSumRow(
              label: order.hasDue ? 'বকেয়া (Due)' : 'পরিশোধিত',
              value: order.hasDue ? formatTaka(order.dueAmount) : '০ ৳',
              bold: true,
              valueColor: order.hasDue ? AppColors.red : AppColors.green,
              labelColor: order.hasDue ? AppColors.red : AppColors.green,
            ),
          ),
          if (order.note.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'নোট: ${order.note}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (settings.memoFooter.trim().isNotEmpty) ...[
            const Divider(height: 22),
            Text(
              settings.memoFooter,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _MemoSumRow extends StatelessWidget {
  const _MemoSumRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.labelColor,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? labelColor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: (bold ? theme.textTheme.titleSmall : theme.textTheme.bodyMedium)
              ?.copyWith(color: labelColor),
        ),
        Text(
          value,
          style: (bold ? theme.textTheme.titleMedium : theme.textTheme.titleSmall)
              ?.copyWith(color: valueColor),
        ),
      ],
    );
  }
}

/// Modal preview dialog allowing one-tap Text or PNG Image share of a Digital Cash Memo.
Future<void> showCashMemoDialog(
  BuildContext context, {
  required OrderRecord order,
  required ShopSettings settings,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _CashMemoSheet(order: order, settings: settings),
  );
}

class _CashMemoSheet extends StatefulWidget {
  const _CashMemoSheet({required this.order, required this.settings});

  final OrderRecord order;
  final ShopSettings settings;

  @override
  State<_CashMemoSheet> createState() => _CashMemoSheetState();
}

class _CashMemoSheetState extends State<_CashMemoSheet> {
  final GlobalKey _memoKey = GlobalKey();
  bool _sharingImage = false;

  Future<void> _shareText() async {
    final text = buildCashMemoText(widget.order, widget.settings);
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        title: 'চালান #${toBnDigits(widget.order.challanNo.toString())}',
      ),
    );
  }

  Future<void> _shareImage() async {
    setState(() => _sharingImage = true);
    try {
      final boundary = _memoKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/go_tailor_challan_${widget.order.challanNo}.png',
      );
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text:
              '${widget.settings.shopName} — চালান #${toBnDigits(widget.order.challanNo.toString())}',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ছবি শেয়ার করা যায়নি: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.55,
        maxChildSize: 0.95,
        expand: false,
        builder: (ctx, scrollController) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Text(
                    'ডিজিটাল ক্যাশ মেমো',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: RepaintBoundary(
                  key: _memoKey,
                  child: DigitalCashMemoCard(
                    order: widget.order,
                    settings: widget.settings,
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _shareText,
                      icon: const Icon(Icons.sms_outlined, size: 20),
                      label: const Text('টেক্সট শেয়ার'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _sharingImage ? null : _shareImage,
                      icon: _sharingImage
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.image_outlined, size: 20),
                      label: const Text('মেমো ছবি শেয়ার'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
