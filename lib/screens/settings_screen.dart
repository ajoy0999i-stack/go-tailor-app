import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/bangla_utils.dart';
import '../core/defaults.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_store.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _exportBackup() async {
    try {
      final jsonStr = await widget.store.exportBackupJson();
      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final file = File('${dir.path}/go_tailor_backup_$stamp.json');
      await file.writeAsString(jsonStr);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          text: 'Go Tailor ডাটা ব্যাকআপ ($stamp)',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ব্যাকআপ এক্সপোর্ট ব্যর্থ হয়েছে: $e')),
        );
      }
    }
  }

  Future<void> _copyBackupToClipboard() async {
    final jsonStr = await widget.store.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: jsonStr));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ব্যাকআপ JSON ক্লিপবোর্ডে কপি হয়েছে।')),
      );
    }
  }

  Future<void> _importBackupFromFile() async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
        dialogTitle: 'ব্যাকআপ JSON ফাইল নির্বাচন করুন',
      );
      if (picked == null) return;
      final content = await picked.xFile.readAsString();
      if (content.trim().isEmpty) return;

      if (!mounted) return;
      final ok = await showConfirmDialog(
        context,
        title: 'ডাটা রিস্টোর করবেন?',
        message: 'ব্যাকআপ ফাইল থেকে সব চালান, কাস্টমারের মাপ ও রেট লিস্ট পুনরুদ্ধার হবে।',
        confirmLabel: 'রিস্টোর করুন',
      );
      if (!ok || !mounted) return;

      final res = await widget.store.importBackupJson(content);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'রিস্টোর সম্পন্ন: ${toBnDigits(res.ordersCount.toString())} চালান, ${toBnDigits(res.customersCount.toString())} মাপ।',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('রিস্টোর ব্যর্থ হয়েছে: $e')),
        );
      }
    }
  }

  Future<void> _importBackupFromPaste() async {
    final ctrl = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('JSON পেস্ট করে রিস্টোর'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: '{"app": "Go Tailor", ...}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('রিস্টোর করুন'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (raw == null || raw.isEmpty || !mounted) return;
    try {
      final res = await widget.store.importBackupJson(raw);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'রিস্টোর সম্পন্ন: ${toBnDigits(res.ordersCount.toString())} চালান।',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('সঠিক JSON নয়: $e')),
        );
      }
    }
  }

  Future<void> _testBanglaVoice() async {
    final spoken = await showVoiceInputSheet(
      context,
      title: 'বাংলা ভয়েস টেস্ট',
      hint: 'যেকোনো কিছু বাংলায় বলে পরীক্ষা করুন',
    );
    if (spoken != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ভয়েস রেজাল্ট: $spoken')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final settings = widget.store.settings;

        return Scaffold(
          appBar: AppBar(title: const Text('সেটিংস')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // 1. দোকান ও মেমো সেটিংস
              _SectionTitle('দোকান ও মেমো সেটিংস'),
              Card(
                child: ListTile(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => _ShopSettingsEditScreen(store: widget.store),
                      ),
                    );
                  },
                  leading: const _IconBox(
                    icon: Icons.storefront_rounded,
                    color: AppColors.primary,
                    bg: AppColors.primarySoft,
                  ),
                  title: Text(settings.shopName, style: theme.textTheme.titleSmall),
                  subtitle: Text(
                    'মালিক: ${settings.ownerName} • ${settings.address}',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
              const SizedBox(height: 16),

              // 2. মাস্টার রেট লিস্ট ম্যানেজার
              _SectionTitle('মাস্টার রেট লিস্ট ম্যানেজার'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                _MasterRateListScreen(store: widget.store),
                          ),
                        );
                      },
                      leading: const _IconBox(
                        icon: Icons.price_change_outlined,
                        color: AppColors.green,
                        bg: AppColors.greenSoft,
                      ),
                      title: Text(
                        'রেট লিস্ট দেখুন ও পরিবর্তন করুন',
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        'মোট ${toBnDigits(widget.store.catalog.length.toString())}টি আইটেম',
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                    const Divider(indent: 66),
                    ListTile(
                      onTap: () async {
                        final ok = await showConfirmDialog(
                          context,
                          title: 'ডিফল্ট রেটে ফিরে যাবেন?',
                          message: 'আপনার সব পরিবর্তিত দাম ডিফল্ট দামে রিসেট হয়ে যাবে।',
                          confirmLabel: 'রিসেট করুন',
                          destructive: true,
                        );
                        if (ok && context.mounted) {
                          await widget.store.resetCatalogToDefaults();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('ডিফল্ট রেট লিস্ট পুনরুদ্ধার হয়েছে।'),
                              ),
                            );
                          }
                        }
                      },
                      leading: const _IconBox(
                        icon: Icons.restart_alt_rounded,
                        color: AppColors.red,
                        bg: AppColors.redSoft,
                      ),
                      title: Text(
                        'ডিফল্ট রেটে ফিরে যান',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: AppColors.red,
                        ),
                      ),
                      subtitle: Text(
                        'সব সেলাই ও কাপড়ের আসল দাম সেট করুন',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. ডাটা ব্যাকআপ ও রিস্টোর
              _SectionTitle('ডাটা ব্যাকআপ ও রিস্টোর'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      onTap: _exportBackup,
                      leading: const _IconBox(
                        icon: Icons.cloud_upload_outlined,
                        color: AppColors.primary,
                        bg: AppColors.primarySoft,
                      ),
                      title: Text(
                        'JSON ব্যাকআপ এক্সপোর্ট',
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        'সব চালান, মাপ ও কাস্টম রেট ফাইল হিসেবে শেয়ার করুন',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const Divider(indent: 66),
                    ListTile(
                      onTap: _importBackupFromFile,
                      leading: const _IconBox(
                        icon: Icons.cloud_download_outlined,
                        color: AppColors.green,
                        bg: AppColors.greenSoft,
                      ),
                      title: Text(
                        'ফাইল থেকে রিস্টোর (Import JSON)',
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        'আগের সেভ করা ব্যাকআপ ফাইল নির্বাচন করুন',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const Divider(indent: 66),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _copyBackupToClipboard,
                              child: const Text('JSON কপি'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _importBackupFromPaste,
                              child: const Text('JSON পেস্ট'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. অ্যাপ কাস্টমাইজেশন
              _SectionTitle('অ্যাপ কাস্টমাইজেশন'),
              Card(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const _IconBox(
                                icon: Icons.text_fields_rounded,
                                color: AppColors.yellowDark,
                                bg: AppColors.yellowSoft,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'লেখার আকার (Font Size)',
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<bool>(
                              segments: const [
                                ButtonSegment(value: false, label: Text('নরমাল')),
                                ButtonSegment(value: true, label: Text('বড় লেখা')),
                              ],
                              selected: {settings.largeFont},
                              onSelectionChanged: (set) {
                                if (set.isNotEmpty) {
                                  widget.store.setLargeFont(set.first);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(indent: 66),
                    ListTile(
                      onTap: _testBanglaVoice,
                      leading: const _IconBox(
                        icon: Icons.mic_rounded,
                        color: AppColors.primary,
                        bg: AppColors.primarySoft,
                      ),
                      title: Text(
                        'বাংলা ভয়েস ইনপুট টেস্ট',
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        'মাইক্রোফোন ও বাংলা স্পিচ রিকগনিশন পরীক্ষা করুন',
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: const Icon(Icons.play_arrow_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Text(
                  'Go Tailor v1.0.0 • ১০০% অফলাইন-ফার্স্ট',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.primary,
            ),
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox({
    required this.icon,
    required this.color,
    required this.bg,
  });

  final IconData icon;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _ShopSettingsEditScreen extends StatefulWidget {
  const _ShopSettingsEditScreen({required this.store});
  final AppStore store;

  @override
  State<_ShopSettingsEditScreen> createState() => _ShopSettingsEditScreenState();
}

class _ShopSettingsEditScreenState extends State<_ShopSettingsEditScreen> {
  late final TextEditingController _shopNameCtrl;
  late final TextEditingController _ownerCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _footerCtrl;

  @override
  void initState() {
    super.initState();
    final s = widget.store.settings;
    _shopNameCtrl = TextEditingController(text: s.shopName);
    _ownerCtrl = TextEditingController(text: s.ownerName);
    _addressCtrl = TextEditingController(text: s.address);
    _phoneCtrl = TextEditingController(text: s.phone);
    _footerCtrl = TextEditingController(text: s.memoFooter);
  }

  @override
  void dispose() {
    _shopNameCtrl.dispose();
    _ownerCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _footerCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await widget.store.updateSettings(
      widget.store.settings.copyWith(
        shopName: _shopNameCtrl.text.trim().isEmpty
            ? 'লামিয়া টেইলার্স'
            : _shopNameCtrl.text.trim(),
        ownerName: _ownerCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        memoFooter: _footerCtrl.text.trim(),
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('দোকানের তথ্য সেভ হয়েছে।')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('দোকান ও মেমো সেটিংস')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          TextField(
            controller: _shopNameCtrl,
            decoration: const InputDecoration(labelText: 'দোকানের নাম'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ownerCtrl,
            decoration: const InputDecoration(labelText: 'মালিকের নাম'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressCtrl,
            decoration: const InputDecoration(labelText: 'ঠিকানা'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'মোবাইল নম্বর'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _footerCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'ক্যাশ মেমো ফুটার নোট'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _save,
            child: const Text('সেভ করুন'),
          ),
        ],
      ),
    );
  }
}

class _MasterRateListScreen extends StatelessWidget {
  const _MasterRateListScreen({required this.store});
  final AppStore store;

  Future<void> _addItem(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'টি');
    var groupId = 'salwar_kamiz';

    final created = await showDialog<CatalogItem>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('নতুন আইটেম যোগ করুন'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: groupId,
                  decoration: const InputDecoration(labelText: 'ক্যাটাগরি'),
                  items: kCatalogGroupTitles.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        groupId = val;
                        if (val == 'yardage_fabric') {
                          unitCtrl.text = 'গজ';
                        } else {
                          unitCtrl.text = 'টি';
                        }
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'আইটেমের নাম'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'দর (৳)',
                          suffixText: '৳',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: unitCtrl,
                        decoration: const InputDecoration(labelText: 'একক'),
                      ),
                    ),
                  ],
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
                if (title.isEmpty || price <= 0) return;
                final isRetail =
                    groupId == 'yardage_fabric' || groupId == 'ready_retail';
                final isYardage = groupId == 'yardage_fabric';
                Navigator.of(ctx).pop(
                  CatalogItem(
                    id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
                    title: title,
                    category: isRetail ? 'retail' : 'tailoring',
                    groupId: groupId,
                    groupTitle: kCatalogGroupTitles[groupId] ?? '',
                    unitPrice: price,
                    unitLabel: unitCtrl.text.trim().isEmpty
                        ? 'টি'
                        : unitCtrl.text.trim(),
                    step: isYardage ? 0.5 : 1.0,
                    isYardage: isYardage,
                    isCustom: true,
                  ),
                );
              },
              child: const Text('যোগ করুন'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
    priceCtrl.dispose();
    unitCtrl.dispose();
    if (created != null) {
      await store.addCatalogItem(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final groups = <String, List<CatalogItem>>{};
        for (final item in store.catalog) {
          groups.putIfAbsent(item.groupTitle, () => []).add(item);
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('মাস্টার রেট লিস্ট'),
            actions: [
              IconButton(
                icon: const Icon(Icons.restart_alt_rounded),
                tooltip: 'ডিফল্ট রেট',
                onPressed: () async {
                  final ok = await showConfirmDialog(
                    context,
                    title: 'ডিফল্ট রেটে ফিরে যাবেন?',
                    message: 'সব দাম প্রাথমিক ডিফল্ট দামে ফিরে যাবে।',
                    confirmLabel: 'রিসেট',
                    destructive: true,
                  );
                  if (ok) await store.resetCatalogToDefaults();
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 84),
            children: groups.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 6),
                      child: Text(
                        entry.key,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Card(
                      child: Column(
                        children: entry.value.asMap().entries.map((e) {
                          final idx = e.key;
                          final item = e.value;
                          return Column(
                            children: [
                              if (idx > 0) const Divider(height: 1),
                              ListTile(
                                title: Text(
                                  item.title,
                                  style: theme.textTheme.titleSmall,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PriceBadgeButton(
                                      price: item.unitPrice,
                                      unitLabel: item.unitLabel,
                                      compact: true,
                                      onTap: () async {
                                        final newPrice =
                                            await showQuickPriceEditDialog(
                                          context,
                                          title: item.title,
                                          currentPrice: item.unitPrice,
                                          unitLabel: item.unitLabel,
                                        );
                                        if (newPrice != null) {
                                          await store.updateCatalogItemPrice(
                                            item.id,
                                            newPrice,
                                          );
                                        }
                                      },
                                    ),
                                    if (item.isCustom)
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20,
                                          color: AppColors.red,
                                        ),
                                        onPressed: () =>
                                            store.deleteCatalogItem(item.id),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addItem(context),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('নতুন আইটেম'),
          ),
        );
      },
    );
  }
}
