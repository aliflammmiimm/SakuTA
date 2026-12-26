import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/wavy_divider.dart';
import '../home/models/sample_transaction.dart';

/// Aturan pencocokan merchant otomatis (pratinjau tahap frontend).
class MerchantRuleItem {
  const MerchantRuleItem({
    required this.id,
    required this.keyword,
    required this.categoryName,
    required this.matchCount,
  });

  final String id;
  final String keyword;
  final String categoryName;
  final int matchCount;

  MerchantRuleItem copyWith({
    String? keyword,
    String? categoryName,
  }) {
    return MerchantRuleItem(
      id: id,
      keyword: keyword ?? this.keyword,
      categoryName: categoryName ?? this.categoryName,
      matchCount: matchCount,
    );
  }
}

/// Sub-halaman untuk melihat, mengedit, menambah, atau menghapus aturan
/// auto-kategorisasi `merchant_rules`.
class MerchantRulesScreen extends StatefulWidget {
  const MerchantRulesScreen({
    super.key,
    required this.initialRules,
    this.availableCategories,
    this.onRulesChanged,
  });

  final List<MerchantRuleItem> initialRules;
  final List<QuickCategoryOption>? availableCategories;
  final ValueChanged<List<MerchantRuleItem>>? onRulesChanged;

  @override
  State<MerchantRulesScreen> createState() => _MerchantRulesScreenState();
}

class _MerchantRulesScreenState extends State<MerchantRulesScreen> {
  late List<MerchantRuleItem> _rules;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _rules = List<MerchantRuleItem>.from(widget.initialRules);
  }

  List<MerchantRuleItem> get _filteredRules {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _rules;
    return _rules
        .where(
          (r) =>
              r.keyword.toLowerCase().contains(q) ||
              r.categoryName.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }

  void _emitChange() {
    widget.onRulesChanged?.call(List<MerchantRuleItem>.unmodifiable(_rules));
  }

  void _deleteRule(String id) {
    setState(() {
      _rules.removeWhere((r) => r.id == id);
    });
    _emitChange();
  }

  Future<void> _openRuleEditor({MerchantRuleItem? existing}) async {
    final catChoices = widget.availableCategories != null &&
            widget.availableCategories!.isNotEmpty
        ? widget.availableCategories!
        : defaultExpenseCategories;
    final keywordCtrl = TextEditingController(text: existing?.keyword ?? '');
    var selectedCategory = existing?.categoryName ?? catChoices.first.name;

    final saved = await showModalBottomSheet<MerchantRuleItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final viewInsets = MediaQuery.of(context).viewInsets.bottom;
            final bottomPad = MediaQuery.of(context).padding.bottom;
            return ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border(
                    top: BorderSide(color: AppColors.border, width: 1),
                    left: BorderSide(color: AppColors.border, width: 1),
                    right: BorderSide(color: AppColors.border, width: 1),
                  ),
                ),
                padding: EdgeInsets.fromLTRB(
                  20,
                  10,
                  20,
                  20 + viewInsets + bottomPad,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.waveBorder,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      existing == null ? 'Tambah Aturan Merchant' : 'Edit Aturan',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Kata Kunci Merchant',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 42,
                      child: TextField(
                        controller: keywordCtrl,
                        decoration: InputDecoration(
                          hintText: 'Contoh: warkop daeng',
                          hintStyle: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF9A978F),
                          ),
                          filled: true,
                          fillColor: AppColors.inputFill,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(
                              color: AppColors.waveBorder,
                              width: 1,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Kategori Otomatis',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: catChoices.map((cat) {
                        final isSelected = selectedCategory == cat.name;
                        return Material(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.inputFill,
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.primaryBorder
                                  : AppColors.waveBorder,
                              width: 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => setSheetState(
                              () => selectedCategory = cat.name,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              child: Text(
                                cat.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: Material(
                        color: AppColors.primary,
                        shape: const StadiumBorder(
                          side: BorderSide(
                            color: AppColors.primaryBorder,
                            width: 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            final kw = keywordCtrl.text.trim().toLowerCase();
                            if (kw.isEmpty) return;
                            final result = existing != null
                                ? existing.copyWith(
                                    keyword: kw,
                                    categoryName: selectedCategory,
                                  )
                                : MerchantRuleItem(
                                    id: 'rule-${DateTime.now().microsecondsSinceEpoch}',
                                    keyword: kw,
                                    categoryName: selectedCategory,
                                    matchCount: 0,
                                  );
                            Navigator.of(context).pop(result);
                          },
                          child: const Center(
                            child: Text(
                              'Simpan Aturan',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    keywordCtrl.dispose();
    if (saved == null || !mounted) return;

    setState(() {
      if (existing != null) {
        final idx = _rules.indexWhere((r) => r.id == existing.id);
        if (idx != -1) _rules[idx] = saved;
      } else {
        _rules.insert(0, saved);
      }
    });
    _emitChange();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredRules;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              // Header dengan tombol kembali.
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 19,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Memori Merchant',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _openRuleEditor(),
                      tooltip: 'Tambah Aturan',
                      icon: const Icon(
                        Icons.add_rounded,
                        size: 24,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const WavyDivider(
                height: 12,
                amplitude: 2.0,
                cycles: 4.5,
                strokeWidth: 1.3,
                color: AppColors.waveBorder,
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 10),
                child: SizedBox(
                  height: 42,
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Cari nama merchant atau kategori...',
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF9A978F),
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 19,
                        color: AppColors.textSecondary,
                      ),
                      filled: true,
                      fillColor: AppColors.inputFill,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: const BorderSide(
                          color: AppColors.waveBorder,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              Expanded(
                child: items.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada aturan merchant yang cocok',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final rule = items[index];
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.inputFill,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.waveBorder,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        rule.keyword,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.infoCardBlue,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: AppColors.infoCardBorder,
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Text(
                                              rule.categoryName,
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '${rule.matchCount}× cocok',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      _openRuleEditor(existing: rule),
                                  tooltip: 'Edit',
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 19,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _deleteRule(rule.id),
                                  tooltip: 'Hapus',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                    color: AppColors.alertCoral,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
