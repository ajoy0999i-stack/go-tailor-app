import 'package:material_ui/material_ui.dart';
import '../core/bangla_utils.dart';
import '../core/defaults.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../widgets/common_widgets.dart';

/// মাপ খাতা — Offline searchable directory of saved customer measurements.
class MeasurementBookScreen extends StatefulWidget {
  const MeasurementBookScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<MeasurementBookScreen> createState() => _MeasurementBookScreenState();
}

class _MeasurementBookScreenState extends State<MeasurementBookScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _voiceSearch() async {
    final spoken = await showVoiceInputSheet(
      context,
      title: 'মাপ খাতা সার্চ',
      hint: 'কাস্টমারের নাম বা ফোন নম্বর বলুন',
    );
    if (spoken != null && mounted) {
      setState(() => _searchCtrl.text = spoken);
    }
  }

  Future<void> _openEditor([CustomerProfile? existing]) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _CustomerMeasurementEditorScreen(
          store: widget.store,
          existing: existing,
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
        final raw = _searchCtrl.text.trim();
        final lower = raw.toLowerCase();
        final normPhone = normalizePhone(raw);

        final customers = widget.store.customers.where((c) {
          if (raw.isEmpty) return true;
          return c.name.toLowerCase().contains(lower) ||
              (normPhone.isNotEmpty && c.normalizedPhone.contains(normPhone)) ||
              c.phone.contains(raw);
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('মাপ খাতা'),
            actions: [
              IconButton(
                icon: const Icon(Icons.person_add_outlined),
                tooltip: 'নতুন মাপ যোগ করুন',
                onPressed: () => _openEditor(),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: PillSearchBar(
                  controller: _searchCtrl,
                  hintText: 'কাস্টমারের নাম বা ফোন...',
                  onChanged: (_) => setState(() {}),
                  onVoiceTap: _voiceSearch,
                ),
              ),
              Expanded(
                child: customers.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.straighten_rounded,
                                size: 46,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'কোনো সংরক্ষিত মাপ নেই',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'নতুন চালান তৈরি করলে বা উপরের + বাটনে চাপ দিলে মাপ এখানে সংরক্ষিত হবে।',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: customers.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final c = customers[idx];
                          final cats = c.measurements
                              .where((m) => m.hasAnyData)
                              .map((m) => getMeasurementCategoryDef(m.category).title)
                              .join(', ');
                          return Card(
                            child: ListTile(
                              onTap: () => _openEditor(c),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: AppColors.primarySoft,
                                foregroundColor: AppColors.primary,
                                child: Text(
                                  c.name.isEmpty ? '?' : c.name.characters.first,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              title: Text(c.name, style: theme.textTheme.titleMedium),
                              subtitle: Text(
                                '${c.phone}${cats.isNotEmpty ? ' • $cats' : ''}',
                                style: theme.textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textMuted,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openEditor(),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('নতুন মাপ'),
          ),
        );
      },
    );
  }
}

class _CustomerMeasurementEditorScreen extends StatefulWidget {
  const _CustomerMeasurementEditorScreen({
    required this.store,
    this.existing,
  });

  final AppStore store;
  final CustomerProfile? existing;

  @override
  State<_CustomerMeasurementEditorScreen> createState() =>
      _CustomerMeasurementEditorScreenState();
}

class _CustomerMeasurementEditorScreenState
    extends State<_CustomerMeasurementEditorScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  String _selectedCat = 'jama';
  final Map<String, GarmentMeasurement> _meas = {};
  final Map<String, Map<String, TextEditingController>> _fieldCtrls = {};
  final Map<String, TextEditingController> _noteCtrls = {};

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _phoneCtrl = TextEditingController(text: widget.existing?.phone ?? '');
    for (final cat in kMeasurementCategories) {
      final saved = widget.existing?.measurements
          .where((m) => m.category == cat.code)
          .firstOrNull;
      _meas[cat.code] = saved ?? GarmentMeasurement(category: cat.code, values: {});
      _fieldCtrls[cat.code] = {
        for (final f in cat.fields)
          f.key: TextEditingController(
            text: saved != null && (saved.values[f.key] ?? 0) > 0
                ? (saved.values[f.key]! % 1 == 0
                    ? saved.values[f.key]!.toInt().toString()
                    : saved.values[f.key]!.toStringAsFixed(1))
                : '',
          ),
      };
      _noteCtrls[cat.code] = TextEditingController(text: saved?.note ?? '');
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    for (final m in _fieldCtrls.values) {
      for (final c in m.values) {
        c.dispose();
      }
    }
    for (final c in _noteCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _voiceFill() async {
    final def = getMeasurementCategoryDef(_selectedCat);
    final spoken = await showVoiceInputSheet(
      context,
      title: '${def.title} মাপ বলুন',
      hint: 'যেমন: লম্বা ৪২ বুক ৩৮ কোমর ৩৪',
    );
    if (spoken == null || !mounted) return;
    final parsed = parseVoiceMeasurements(spoken, def.keywordMap);
    setState(() {
      final ctrls = _fieldCtrls[_selectedCat]!;
      parsed.forEach((k, v) {
        if (ctrls.containsKey(k)) {
          ctrls[k]!.text =
              v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
        }
      });
    });
  }

  Future<void> _save() async {
    final phone = _phoneCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    if (normalizePhone(phone).isEmpty || name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('কাস্টমারের নাম ও মোবাইল নম্বর লিখুন।')),
      );
      return;
    }

    final list = <GarmentMeasurement>[];
    for (final cat in kMeasurementCategories) {
      final values = <String, double>{};
      _fieldCtrls[cat.code]!.forEach((key, ctrl) {
        final v = parseBnDouble(ctrl.text);
        if (v != null && v > 0) values[key] = v;
      });
      final gm = GarmentMeasurement(
        category: cat.code,
        values: values,
        styleTags: _meas[cat.code]?.styleTags ?? const [],
        note: _noteCtrls[cat.code]!.text.trim(),
      );
      if (gm.hasAnyData) list.add(gm);
    }

    await widget.store.saveCustomerProfile(
      CustomerProfile(
        normalizedPhone: normalizePhone(phone),
        phone: phone,
        name: name,
        measurements: list,
        updatedAt: DateTime.now(),
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final def = getMeasurementCategoryDef(_selectedCat);
    final ctrls = _fieldCtrls[_selectedCat]!;
    final tags = _meas[_selectedCat]?.styleTags ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'নতুন মাপ' : 'মাপ সম্পাদনা'),
        actions: [
          if (widget.existing != null)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
              onPressed: () async {
                final ok = await showConfirmDialog(
                  context,
                  title: 'মাপ মুছবেন?',
                  message: '${widget.existing!.name} এর সংরক্ষিত মাপ মুছে যাবে।',
                  confirmLabel: 'মুছুন',
                  destructive: true,
                );
                if (ok && context.mounted) {
                  await widget.store.deleteCustomer(widget.existing!.normalizedPhone);
                  if (context.mounted) Navigator.of(context).pop();
                }
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'কাস্টমারের নাম',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            enabled: widget.existing == null,
            decoration: const InputDecoration(
              labelText: 'মোবাইল নম্বর',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text('মাপের ধরন', style: theme.textTheme.titleMedium),
              ),
              FilledButton.tonalIcon(
                onPressed: _voiceFill,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primarySoft,
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(0, 36),
                ),
                icon: const Icon(Icons.mic_rounded, size: 18),
                label: const Text('ভয়েস মাপ'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: kMeasurementCategories
                  .map(
                    (cat) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat.title),
                        selected: cat.code == _selectedCat,
                        onSelected: (_) => setState(() => _selectedCat = cat.code),
                      ),
                    ),
                  )
                  .toList(),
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
              final f = def.fields[idx];
              return TextField(
                controller: ctrls[f.key],
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: f.label, suffixText: '"'),
              );
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: def.styleTags.map((tag) {
              final active = tags.contains(tag);
              return FilterChip(
                label: Text(tag),
                selected: active,
                onSelected: (val) {
                  setState(() {
                    final next = List<String>.from(tags);
                    if (val) {
                      next.add(tag);
                    } else {
                      next.remove(tag);
                    }
                    _meas[_selectedCat] =
                        _meas[_selectedCat]!.copyWith(styleTags: next);
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrls[_selectedCat],
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'নোট'),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _save,
            child: const Text('মাপ সেভ করুন'),
          ),
        ],
      ),
    );
  }
}
