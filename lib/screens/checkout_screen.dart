import 'package:material_ui/material_ui.dart';
import '../core/bangla_utils.dart';
import '../core/defaults.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../widgets/cash_memo_widget.dart';
import '../widgets/common_widgets.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    super.key,
    required this.store,
    required this.initialItems,
  });

  final AppStore store;
  final List<OrderItem> initialItems;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _advanceCtrl = TextEditingController();
  final TextEditingController _orderNoteCtrl = TextEditingController();

  late DateTime _deliveryDate;
  String _selectedMeasCategory = 'jama';
  final Map<String, GarmentMeasurement> _measurements = {};
  final Map<String, Map<String, TextEditingController>> _measControllers = {};
  final Map<String, TextEditingController> _measNoteControllers = {};
  bool _saving = false;
  String? _autoFilledCustomerName;

  double get _totalAmount =>
      widget.initialItems.fold<double>(0.0, (s, i) => s + i.lineTotal);

  double get _advanceAmount =>
      (parseBnDouble(_advanceCtrl.text) ?? 0.0).clamp(0.0, _totalAmount);

  double get _dueAmount =>
      (_totalAmount - _advanceAmount).clamp(0.0, double.infinity);

  @override
  void initState() {
    super.initState();
    _deliveryDate = DateTime.now().add(const Duration(days: 3));
    for (final cat in kMeasurementCategories) {
      _measurements[cat.code] = GarmentMeasurement(category: cat.code, values: {});
      _measControllers[cat.code] = {
        for (final f in cat.fields) f.key: TextEditingController(),
      };
      _measNoteControllers[cat.code] = TextEditingController();
    }
    _phoneCtrl.addListener(_tryAutoFillByPhone);
    // Smartly pre-select relevant measurement category based on items
    _autoSelectCategory();
  }

  void _autoSelectCategory() {
    final titles = widget.initialItems.map((i) => i.title).join(' ');
    if (titles.contains('ব্লাউজ')) {
      _selectedMeasCategory = 'blouse';
    } else if (titles.contains('বোরকা') || titles.contains('আবায়া')) {
      _selectedMeasCategory = 'burka';
    } else if (titles.contains('পেটিকোট') || titles.contains('স্কার্ট')) {
      _selectedMeasCategory = 'petticoat';
    } else if (titles.contains('সালোয়ার') && !titles.contains('কামিজ')) {
      _selectedMeasCategory = 'salwar';
    }
  }

  @override
  void dispose() {
    _phoneCtrl.removeListener(_tryAutoFillByPhone);
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _advanceCtrl.dispose();
    _orderNoteCtrl.dispose();
    for (final m in _measControllers.values) {
      for (final c in m.values) {
        c.dispose();
      }
    }
    for (final c in _measNoteControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _tryAutoFillByPhone() {
    final normalized = normalizePhone(_phoneCtrl.text);
    if (normalized.length < 7) {
      if (_autoFilledCustomerName != null) {
        setState(() => _autoFilledCustomerName = null);
      }
      return;
    }
    final match = widget.store.findCustomerByPhone(normalized);
    if (match != null && _autoFilledCustomerName != match.name) {
      setState(() {
        _autoFilledCustomerName = match.name;
        if (_nameCtrl.text.trim().isEmpty) {
          _nameCtrl.text = match.name;
        }
        // Populate saved measurements
        for (final saved in match.measurements) {
          _measurements[saved.category] = saved;
          final fieldCtrls = _measControllers[saved.category];
          if (fieldCtrls != null) {
            saved.values.forEach((k, v) {
              if (fieldCtrls.containsKey(k)) {
                fieldCtrls[k]!.text = v % 1 == 0
                    ? v.toInt().toString()
                    : v.toStringAsFixed(1);
              }
            });
          }
          _measNoteControllers[saved.category]?.text = saved.note;
        }
      });
    }
  }

  Future<void> _voiceFillName() async {
    final spoken = await showVoiceInputSheet(
      context,
      title: 'কাস্টমারের নাম বলুন',
      hint: 'যেমন: ফারজানা ইসলাম',
    );
    if (spoken != null && mounted) {
      setState(() => _nameCtrl.text = spoken);
    }
  }

  Future<void> _voiceFillNote() async {
    final spoken = await showVoiceInputSheet(
      context,
      title: 'অর্ডার নোট বলুন',
      hint: 'যেমন: গলায় পাইপিন হবে, তাড়াতাড়ি লাগবে',
    );
    if (spoken != null && mounted) {
      setState(() {
        _orderNoteCtrl.text = _orderNoteCtrl.text.trim().isEmpty
            ? spoken
            : '${_orderNoteCtrl.text.trim()}, $spoken';
      });
    }
  }

  Future<void> _voiceFillMeasurements() async {
    final def = getMeasurementCategoryDef(_selectedMeasCategory);
    final spoken = await showVoiceInputSheet(
      context,
      title: '${def.title} মাপ বলুন',
      hint: 'যেমন: লম্বা ৪২ বুক ৩৮ কোমর ৩৪ হাতা ১৬.৫',
    );
    if (spoken == null || !mounted) return;
    final parsed = parseVoiceMeasurements(spoken, def.keywordMap);
    if (parsed.isEmpty) {
      setState(() {
        final nc = _measNoteControllers[_selectedMeasCategory]!;
        nc.text = nc.text.trim().isEmpty ? spoken : '${nc.text.trim()}, $spoken';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ভয়েস টেক্সটটি মাপের নোটে যোগ করা হয়েছে।')),
      );
      return;
    }
    setState(() {
      final ctrls = _measControllers[_selectedMeasCategory]!;
      parsed.forEach((k, v) {
        if (ctrls.containsKey(k)) {
          ctrls[k]!.text =
              v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
        }
      });
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${toBnDigits(parsed.length.toString())}টি মাপ স্বয়ংক্রিয়ভাবে বসে গেছে!',
        ),
      ),
    );
  }

  Future<void> _pickDeliveryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deliveryDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() => _deliveryDate = picked);
    }
  }

  List<GarmentMeasurement> _collectMeasurements() {
    final list = <GarmentMeasurement>[];
    for (final cat in kMeasurementCategories) {
      final values = <String, double>{};
      final ctrls = _measControllers[cat.code]!;
      ctrls.forEach((key, ctrl) {
        final val = parseBnDouble(ctrl.text);
        if (val != null && val > 0) values[key] = val;
      });
      final tags = _measurements[cat.code]?.styleTags ?? const [];
      final note = _measNoteControllers[cat.code]?.text.trim() ?? '';
      final gm = GarmentMeasurement(
        category: cat.code,
        values: values,
        styleTags: tags,
        note: note,
      );
      if (gm.hasAnyData) list.add(gm);
    }
    return list;
  }

  Future<void> _saveOrder() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final saved = await widget.store.createOrder(
        customerName: _nameCtrl.text,
        customerPhone: _phoneCtrl.text,
        deliveryDate: _deliveryDate,
        items: widget.initialItems,
        measurements: _collectMeasurements(),
        advanceAmount: _advanceAmount,
        note: _orderNoteCtrl.text,
      );
      if (!mounted) return;
      await showCashMemoDialog(
        context,
        order: saved,
        settings: widget.store.settings,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final def = getMeasurementCategoryDef(_selectedMeasCategory);
    final currentTags = _measurements[_selectedMeasCategory]?.styleTags ?? [];
    final fieldCtrls = _measControllers[_selectedMeasCategory]!;
    final noteCtrl = _measNoteControllers[_selectedMeasCategory]!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'মাপ ও কাস্টমার (#${toBnDigits(widget.store.nextChallanNo.toString())})',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Customer Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('কাস্টমার তথ্য', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'মোবাইল নম্বর (লিখলে অটো-ফিল হবে)',
                      prefixIcon: Icon(Icons.phone_outlined),
                      hintText: '017XXXXXXXX',
                    ),
                  ),
                  if (_autoFilledCustomerName != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.greenSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: AppColors.green,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'পুরাতন মাপ ও নাম পাওয়া গেছে: $_autoFilledCustomerName',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'কাস্টমারের নাম',
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.mic_rounded, color: AppColors.primary),
                        tooltip: 'ভয়েস দিয়ে নাম লিখুন',
                        onPressed: _voiceFillName,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: _pickDeliveryDate,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'ডেলিভারি তারিখ',
                        prefixIcon: Icon(Icons.event_outlined),
                        suffixIcon: Icon(Icons.edit_calendar_outlined),
                      ),
                      child: Text(
                        formatBnDate(_deliveryDate, includeWeekday: true),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 5-Category Garment Measurements Card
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
                          'মাপ (ইঞ্চি)',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _voiceFillMeasurements,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primarySoft,
                          foregroundColor: AppColors.primary,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(Icons.mic_rounded, size: 18),
                        label: const Text('ভয়েস মাপ'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: kMeasurementCategories.map((cat) {
                        final selected = cat.code == _selectedMeasCategory;
                        final hasData = _measControllers[cat.code]!
                                .values
                                .any((c) => c.text.trim().isNotEmpty) ||
                            (_measurements[cat.code]?.styleTags.isNotEmpty ??
                                false);
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(hasData ? '${cat.title} ✓' : cat.title),
                            selected: selected,
                            onSelected: (_) => setState(
                              () => _selectedMeasCategory = cat.code,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: def.fields.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      mainAxisExtent: 58,
                    ),
                    itemBuilder: (_, idx) {
                      final field = def.fields[idx];
                      return TextField(
                        controller: fieldCtrls[field.key],
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: field.label,
                          suffixText: '"',
                          fillColor: AppColors.background,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Text('ডিজাইন ও স্টাইল ট্যাগ', style: theme.textTheme.labelMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: def.styleTags.map((tag) {
                      final active = currentTags.contains(tag);
                      return FilterChip(
                        label: Text(tag),
                        selected: active,
                        onSelected: (val) {
                          setState(() {
                            final existing = List<String>.from(currentTags);
                            if (val) {
                              existing.add(tag);
                            } else {
                              existing.remove(tag);
                            }
                            _measurements[_selectedMeasCategory] =
                                (_measurements[_selectedMeasCategory] ??
                                        GarmentMeasurement(
                                          category: _selectedMeasCategory,
                                          values: {},
                                        ))
                                    .copyWith(styleTags: existing);
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: '${def.title} নোট',
                      fillColor: AppColors.background,
                      hintText: 'বিশেষ ডিজাইন বা নির্দেশনা...',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Billing Summary & Advance / Due Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('বিল ও অগ্রিম হিসাব', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  ...widget.initialItems.map(
                    (i) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${i.title} (${formatQty(i.quantity)} ${i.unitLabel})',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          Text(
                            formatTaka(i.lineTotal),
                            style: theme.textTheme.titleSmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('মোট বিল', style: theme.textTheme.titleMedium),
                      Text(
                        formatTaka(_totalAmount),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _advanceCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'অগ্রিম / জমা টাকা',
                      prefixIcon: Icon(Icons.payments_outlined),
                      suffixText: '৳',
                      fillColor: AppColors.background,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionChip(
                        label: const Text('পুরো বাকি (০৳)'),
                        onPressed: () => setState(() => _advanceCtrl.text = '0'),
                      ),
                      ActionChip(
                        label: const Text('অর্ধেক অগ্রিম'),
                        onPressed: () => setState(() {
                          final half = (_totalAmount / 2).round();
                          _advanceCtrl.text = half.toString();
                        }),
                      ),
                      ActionChip(
                        label: const Text('পুরো পরিশোধ'),
                        onPressed: () => setState(() {
                          _advanceCtrl.text = _totalAmount % 1 == 0
                              ? _totalAmount.toInt().toString()
                              : _totalAmount.toStringAsFixed(1);
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color:
                          _dueAmount > 0 ? AppColors.redSoft : AppColors.greenSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _dueAmount > 0 ? 'বকেয়া (Due)' : 'সম্পূর্ণ পরিশোধিত',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: _dueAmount > 0
                                ? AppColors.red
                                : AppColors.green,
                          ),
                        ),
                        Text(
                          formatTaka(_dueAmount),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: _dueAmount > 0
                                ? AppColors.red
                                : AppColors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _orderNoteCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'অর্ডার নোট (ঐচ্ছিক)',
                      fillColor: AppColors.background,
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.mic_rounded, color: AppColors.primary),
                        tooltip: 'ভয়েস দিয়ে নোট লিখুন',
                        onPressed: _voiceFillNote,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.of(context).padding.bottom + 12,
        ),
        decoration: const BoxDecoration(
          color: AppColors.background,
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: FilledButton.icon(
          onPressed: _saving ? null : _saveOrder,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
          icon: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_circle_outline_rounded),
          label: const Text('চালান সেভ ও ক্যাশ মেমো দেখুন'),
        ),
      ),
    );
  }
}
