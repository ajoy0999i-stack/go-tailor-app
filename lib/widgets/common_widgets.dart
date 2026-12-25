import 'package:material_ui/material_ui.dart';
import '../core/bangla_utils.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/voice_service.dart';

/// Soft green badge showing offline-first readiness.
class OfflineBadge extends StatelessWidget {
  const OfflineBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.greenSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.green.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'অফলাইন চালু',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.green,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

/// Floating pill-shaped search bar with integrated Bangla voice search mic button.
class PillSearchBar extends StatelessWidget {
  const PillSearchBar({
    super.key,
    required this.controller,
    required this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.onVoiceTap,
    this.onClear,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onVoiceTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: AppColors.textSecondary, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: hintText,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              color: AppColors.textMuted,
              visualDensity: VisualDensity.compact,
              tooltip: 'মুছুন',
              onPressed: () {
                controller.clear();
                onClear?.call();
                onChanged?.call('');
              },
            ),
          IconButton(
            icon: const Icon(Icons.mic_rounded, color: AppColors.primary, size: 22),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primarySoft,
              minimumSize: const Size(36, 36),
              padding: EdgeInsets.zero,
            ),
            tooltip: 'বাংলা ভয়েস সার্চ',
            onPressed: onVoiceTap,
          ),
        ],
      ),
    );
  }
}

/// Compact status chip using Google accent palette.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      OrderStatus.pending => (AppColors.yellowSoft, AppColors.yellowDark),
      OrderStatus.ready => (AppColors.primarySoft, AppColors.primary),
      OrderStatus.delivered => (AppColors.greenSoft, AppColors.green),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.labelBn,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

/// Tappable price badge encouraging instant tap-to-edit persistent rate updates.
class PriceBadgeButton extends StatelessWidget {
  const PriceBadgeButton({
    super.key,
    required this.price,
    required this.unitLabel,
    required this.onTap,
    this.compact = false,
  });

  final double price;
  final String unitLabel;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 4 : 5,
        ),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${formatTaka(price)}/$unitLabel',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.edit_rounded,
              size: 12,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact quick-edit dialog with numeric keypad, quick +/- buttons (-50, -10, +10, +50), and "সেভ করুন".
Future<double?> showQuickPriceEditDialog(
  BuildContext context, {
  required String title,
  required double currentPrice,
  String unitLabel = 'টি',
}) {
  return showDialog<double>(
    context: context,
    builder: (ctx) => _QuickPriceEditDialog(
      title: title,
      currentPrice: currentPrice,
      unitLabel: unitLabel,
    ),
  );
}

class _QuickPriceEditDialog extends StatefulWidget {
  const _QuickPriceEditDialog({
    required this.title,
    required this.currentPrice,
    required this.unitLabel,
  });

  final String title;
  final double currentPrice;
  final String unitLabel;

  @override
  State<_QuickPriceEditDialog> createState() => _QuickPriceEditDialogState();
}

class _QuickPriceEditDialogState extends State<_QuickPriceEditDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.currentPrice % 1 == 0
          ? widget.currentPrice.toInt().toString()
          : widget.currentPrice.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _adjust(double delta) {
    final current = parseBnDouble(_controller.text) ?? widget.currentPrice;
    final next = (current + delta).clamp(0.0, 999999.0);
    setState(() {
      _controller.text =
          next % 1 == 0 ? next.toInt().toString() : next.toStringAsFixed(1);
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(
            'দাম পরিবর্তন করুন (প্রতি ${widget.unitLabel})',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: AppColors.primary,
            ),
            decoration: const InputDecoration(
              suffixText: '৳',
              hintText: '0',
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _DeltaChip(label: '-৫০', onTap: () => _adjust(-50), isNeg: true),
              _DeltaChip(label: '-১০', onTap: () => _adjust(-10), isNeg: true),
              _DeltaChip(label: '+১০', onTap: () => _adjust(10), isNeg: false),
              _DeltaChip(label: '+৫০', onTap: () => _adjust(50), isNeg: false),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'এই দাম স্থায়ীভাবে সেভ হবে।',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('বাতিল'),
        ),
        FilledButton(
          onPressed: () {
            final value = parseBnDouble(_controller.text);
            if (value == null || value < 0) return;
            Navigator.of(context).pop(value);
          },
          child: const Text('সেভ করুন'),
        ),
      ],
    );
  }
}

class _DeltaChip extends StatelessWidget {
  const _DeltaChip({
    required this.label,
    required this.onTap,
    required this.isNeg,
  });

  final String label;
  final VoidCallback onTap;
  final bool isNeg;

  @override
  Widget build(BuildContext context) {
    final bg = isNeg ? AppColors.redSoft : AppColors.greenSoft;
    final fg = isNeg ? AppColors.red : AppColors.green;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(color: fg),
        ),
      ),
    );
  }
}

/// Interactive Bangla voice input bottom sheet.
Future<String?> showVoiceInputSheet(
  BuildContext context, {
  String title = 'বাংলায় বলুন...',
  String hint = 'যেমন: রহিমা খাতুন / 01712... / লম্বা ৪২ বুক ৩৮',
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _VoiceInputSheet(title: title, hint: hint),
  );
}

class _VoiceInputSheet extends StatefulWidget {
  const _VoiceInputSheet({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  State<_VoiceInputSheet> createState() => _VoiceInputSheetState();
}

class _VoiceInputSheetState extends State<_VoiceInputSheet> {
  String _text = '';
  String? _error;
  bool _listening = false;
  bool _initializing = true;

  @override
  void initState() {
    super.initState();
    _startVoice();
  }

  @override
  void dispose() {
    VoiceService.instance.stop();
    super.dispose();
  }

  Future<void> _startVoice() async {
    setState(() {
      _initializing = true;
      _error = null;
    });
    final init = await VoiceService.instance.ensureInitialized(
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _listening = false);
        }
      },
      onError: (err) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _error = 'শোনা যায়নি ($err)। আবার চেষ্টা করুন।';
        });
      },
    );

    if (!mounted) return;
    if (!init.available) {
      setState(() {
        _initializing = false;
        _listening = false;
        _error = init.errorMessage;
      });
      return;
    }

    setState(() {
      _initializing = false;
      _listening = true;
    });

    try {
      await VoiceService.instance.startListening(
        onResult: (words, isFinal) {
          if (!mounted) return;
          setState(() {
            _text = words;
            if (isFinal) _listening = false;
          });
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _listening = false;
        _error = 'ভয়েস চালু করা যায়নি: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 16),
            Text(widget.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              widget.hint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: _listening ? () => VoiceService.instance.stop() : _startVoice,
              borderRadius: BorderRadius.circular(99),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: _listening ? AppColors.red : AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: (_listening ? AppColors.red : AppColors.primary)
                          .withValues(alpha: 0.28),
                      blurRadius: _listening ? 22 : 10,
                      spreadRadius: _listening ? 4 : 0,
                    ),
                  ],
                ),
                child: Icon(
                  _listening ? Icons.stop_rounded : Icons.mic_rounded,
                  color: Colors.white,
                  size: 38,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _initializing
                  ? 'মাইক্রোফোন প্রস্তুত হচ্ছে...'
                  : _listening
                      ? 'শুনছি... কথা বলুন'
                      : 'আবার বলতে মাইকে ট্যাপ করুন',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: _listening ? AppColors.red : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.redSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: AppColors.red),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                _text.isEmpty ? 'এখানে লেখা দেখা যাবে...' : _text,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: _text.isEmpty ? AppColors.textMuted : AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('বাতিল'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _text.trim().isEmpty
                        ? null
                        : () => Navigator.of(context).pop(_text.trim()),
                    child: const Text('ব্যবহার করুন'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Reusable challan preview card used in Home and Challan List.
class OrderCardTile extends StatelessWidget {
  const OrderCardTile({
    super.key,
    required this.order,
    required this.onTap,
  });

  final OrderRecord order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final itemSummary = order.items.isEmpty
        ? 'কোন আইটেম নেই'
        : order.items
            .take(2)
            .map((i) => '${i.title} (${formatQty(i.quantity)} ${i.unitLabel})')
            .join(', ') +
            (order.items.length > 2
                ? ' +${toBnDigits((order.items.length - 2).toString())}'
                : '');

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
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '#${toBnDigits(order.challanNo.toString())}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      order.customerName,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  StatusBadge(status: order.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                itemSummary,
                style: theme.textTheme.bodyMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.phone_outlined, size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    order.customerPhone.isEmpty ? 'ফোন নেই' : order.customerPhone,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.event_outlined, size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    'ডেলিভারি: ${formatBnShortDate(order.deliveryDate)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const Spacer(),
                  if (order.hasDue)
                    Text(
                      'বকেয়া ${formatTaka(order.dueAmount)}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.red,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  else
                    Text(
                      'পরিশোধিত',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.green,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Clean confirmation dialog.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'হ্যাঁ',
  String cancelLabel = 'না',
  bool destructive = false,
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title, style: Theme.of(ctx).textTheme.titleMedium),
      content: Text(message, style: Theme.of(ctx).textTheme.bodyMedium),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: AppColors.red)
              : null,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return res == true;
}
