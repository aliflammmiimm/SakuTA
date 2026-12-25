import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/wavy_divider.dart';

/// Jenis kategori transaksi.
enum CategoryType {
  expense,
  income,
}

/// Model kategori transaksi untuk tahap frontend.
class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.tintColor,
    this.isDefault = true,
  });

  final String id;
  final String name;
  final CategoryType type;
  final IconData icon;
  final Color tintColor;
  final bool isDefault;

  CategoryItem copyWith({
    String? name,
    IconData? icon,
    Color? tintColor,
  }) {
    return CategoryItem(
      id: id,
      name: name ?? this.name,
      type: type,
      icon: icon ?? this.icon,
      tintColor: tintColor ?? this.tintColor,
      isDefault: isDefault,
    );
  }
}

const List<Color> _pastelColorChoices = <Color>[
  Color(0xFFF7DAD6), // Soft Blush Pink
  Color(0xFFC8DDF0), // Pastel Blue
  Color(0xFFFEF3C7), // Warm Butter Yellow
  Color(0xFFDEE9DB), // Soft Sage Green
  Color(0xFFF3E8FF), // Soft Lavender
  Color(0xFFEAE6D7), // Warm Sand
];

const List<IconData> _categoryIconChoices = <IconData>[
  Icons.restaurant_rounded,
  Icons.directions_bus_outlined,
  Icons.menu_book_outlined,
  Icons.home_outlined,
  Icons.local_cafe_outlined,
  Icons.category_outlined,
  Icons.payments_outlined,
  Icons.school_outlined,
  Icons.laptop_mac_outlined,
  Icons.shopping_bag_outlined,
];

List<CategoryItem> _buildInitialCategories() {
  return const <CategoryItem>[
    // Pengeluaran.
    CategoryItem(
      id: 'exp-1',
      name: 'Makan & Minum',
      type: CategoryType.expense,
      icon: Icons.restaurant_rounded,
      tintColor: Color(0xFFF7DAD6),
    ),
    CategoryItem(
      id: 'exp-2',
      name: 'Transport',
      type: CategoryType.expense,
      icon: Icons.directions_bus_outlined,
      tintColor: Color(0xFFC8DDF0),
    ),
    CategoryItem(
      id: 'exp-3',
      name: 'Akademik',
      type: CategoryType.expense,
      icon: Icons.menu_book_outlined,
      tintColor: Color(0xFFFEF3C7),
    ),
    CategoryItem(
      id: 'exp-4',
      name: 'Kebutuhan Kos',
      type: CategoryType.expense,
      icon: Icons.home_outlined,
      tintColor: Color(0xFFDEE9DB),
    ),
    CategoryItem(
      id: 'exp-5',
      name: 'Jajan & Kopi',
      type: CategoryType.expense,
      icon: Icons.local_cafe_outlined,
      tintColor: Color(0xFFF3E8FF),
    ),
    CategoryItem(
      id: 'exp-6',
      name: 'Lainnya',
      type: CategoryType.expense,
      icon: Icons.category_outlined,
      tintColor: Color(0xFFEAE6D7),
    ),

    // Pemasukan.
    CategoryItem(
      id: 'inc-1',
      name: 'Uang Bulanan',
      type: CategoryType.income,
      icon: Icons.payments_outlined,
      tintColor: Color(0xFFDEE9DB),
    ),
    CategoryItem(
      id: 'inc-2',
      name: 'Beasiswa',
      type: CategoryType.income,
      icon: Icons.school_outlined,
      tintColor: Color(0xFFC8DDF0),
    ),
    CategoryItem(
      id: 'inc-3',
      name: 'Freelance',
      type: CategoryType.income,
      icon: Icons.laptop_mac_outlined,
      tintColor: Color(0xFFFEF3C7),
    ),
    CategoryItem(
      id: 'inc-4',
      name: 'Lainnya',
      type: CategoryType.income,
      icon: Icons.category_outlined,
      tintColor: Color(0xFFEAE6D7),
    ),
  ];
}

/// Sub-halaman **Kategori Transaksi** dengan tab Pengeluaran / Pemasukan.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({
    super.key,
    this.initialCategories,
    this.onCategoriesChanged,
  });

  final List<CategoryItem>? initialCategories;
  final ValueChanged<List<CategoryItem>>? onCategoriesChanged;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  CategoryType _activeTab = CategoryType.expense;
  late List<CategoryItem> _categories;

  @override
  void initState() {
    super.initState();
    _categories = widget.initialCategories != null
        ? List<CategoryItem>.from(widget.initialCategories!)
        : _buildInitialCategories();
  }

  List<CategoryItem> get _filtered => _categories
      .where((c) => c.type == _activeTab)
      .toList(growable: false);

  Future<void> _openEditor({CategoryItem? existing}) async {
    final result = await showModalBottomSheet<_CategoryEditorResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
      builder: (_) => _CategoryEditorSheet(
        type: existing?.type ?? _activeTab,
        existing: existing,
      ),
    );

    if (result == null || !mounted) return;
    setState(() {
      if (result.deleted && existing != null) {
        _categories.removeWhere((c) => c.id == existing.id);
      } else if (result.item != null) {
        if (existing != null) {
          final idx = _categories.indexWhere((c) => c.id == existing.id);
          if (idx != -1) _categories[idx] = result.item!;
        } else {
          _categories.add(result.item!);
        }
      }
    });
    widget.onCategoriesChanged?.call(List<CategoryItem>.unmodifiable(_categories));
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final items = _filtered;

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
          bottom: false,
          child: Column(
            children: [
              // Header: tombol kembali bulat + judul tengah.
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 38,
                      height: 38,
                      child: Material(
                        color: AppColors.inputFill,
                        shape: const CircleBorder(
                          side: BorderSide(
                            color: AppColors.waveBorder,
                            width: 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          child: const Center(
                            child: Icon(
                              Icons.chevron_left_rounded,
                              size: 22,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Kategori Transaksi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 38),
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

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                  children: [
                    // Segmented toggle Pengeluaran | Pemasukan.
                    _CategoryTypeToggle(
                      activeType: _activeTab,
                      onChanged: (type) => setState(() => _activeTab = type),
                    ),
                    const SizedBox(height: 18),

                    // Grid 2 kolom kategori.
                    ...List.generate((items.length + 1) ~/ 2, (rowIndex) {
                      final first = items[rowIndex * 2];
                      final secondIndex = rowIndex * 2 + 1;
                      final second =
                          secondIndex < items.length ? items[secondIndex] : null;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: _CategoryGridCard(
                                item: first,
                                onEdit: () => _openEditor(existing: first),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: second != null
                                  ? _CategoryGridCard(
                                      item: second,
                                      onEdit: () =>
                                          _openEditor(existing: second),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // Tombol bawah + Tambah Kategori.
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  8,
                  24,
                  bottomPad > 0 ? bottomPad + 12 : 24,
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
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
                      onTap: () => _openEditor(),
                      splashColor:
                          AppColors.primaryTint.withValues(alpha: 0.45),
                      child: const Center(
                        child: Text(
                          '+ Tambah Kategori',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTypeToggle extends StatelessWidget {
  const _CategoryTypeToggle({
    required this.activeType,
    required this.onChanged,
  });

  final CategoryType activeType;
  final ValueChanged<CategoryType> onChanged;

  @override
  Widget build(BuildContext context) {
    final isExpense = activeType == CategoryType.expense;

    return Container(
      height: 44,
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        color: AppColors.cashBadgeBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.waveBorder, width: 1),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment:
                isExpense ? Alignment.centerLeft : Alignment.centerRight,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.primaryBorder,
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(CategoryType.expense),
                  child: Center(
                    child: Text(
                      'Pengeluaran',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isExpense ? FontWeight.w700 : FontWeight.w500,
                        color: isExpense
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(CategoryType.income),
                  child: Center(
                    child: Text(
                      'Pemasukan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            !isExpense ? FontWeight.w700 : FontWeight.w500,
                        color: !isExpense
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryGridCard extends StatelessWidget {
  const _CategoryGridCard({
    required this.item,
    required this.onEdit,
  });

  final CategoryItem item;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.inputFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.waveBorder, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        splashColor: AppColors.primaryTint.withValues(alpha: 0.3),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: item.tintColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.waveBorder.withValues(alpha: 0.65),
                        width: 0.9,
                      ),
                    ),
                    child: Icon(
                      item.icon,
                      size: 19,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AppColors.textSecondary.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryEditorResult {
  const _CategoryEditorResult({
    this.item,
    this.deleted = false,
  });

  final CategoryItem? item;
  final bool deleted;
}

class _CategoryEditorSheet extends StatefulWidget {
  const _CategoryEditorSheet({
    required this.type,
    this.existing,
  });

  final CategoryType type;
  final CategoryItem? existing;

  @override
  State<_CategoryEditorSheet> createState() => _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends State<_CategoryEditorSheet> {
  late final TextEditingController _nameController;
  late Color _tintColor;
  late IconData _icon;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _tintColor = existing?.tintColor ?? _pastelColorChoices.first;
    _icon = existing?.icon ?? _categoryIconChoices.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final existing = widget.existing;
    final item = existing != null
        ? existing.copyWith(name: name, icon: _icon, tintColor: _tintColor)
        : CategoryItem(
            id: 'cat-${DateTime.now().microsecondsSinceEpoch}',
            name: name,
            type: widget.type,
            icon: _icon,
            tintColor: _tintColor,
            isDefault: false,
          );

    Navigator.of(context).pop(_CategoryEditorResult(item: item));
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final isEditing = widget.existing != null;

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
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            10,
            24,
            viewInsets + (bottomPad > 0 ? bottomPad : 22),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.waveBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEditing ? 'Edit Kategori' : 'Tambah Kategori',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: Material(
                      color: AppColors.inputFill,
                      shape: const CircleBorder(
                        side: BorderSide(
                          color: AppColors.waveBorder,
                          width: 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        child: const Center(
                          child: Icon(
                            Icons.close_rounded,
                            size: 19,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const WavyDivider(
                height: 10,
                amplitude: 1.8,
                cycles: 5.0,
                strokeWidth: 1.2,
                color: AppColors.waveBorder,
              ),
              const SizedBox(height: 16),

              // Pratinjau ikon & warna kategori.
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _tintColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.waveBorder, width: 1.1),
                  ),
                  child: Icon(_icon, size: 26, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Nama Kategori',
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
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    hintText: 'Contoh: Kesehatan',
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
                'Warna Pastel',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: _pastelColorChoices.map((color) {
                  final selected = _tintColor == color;
                  return InkWell(
                    onTap: () => setState(() => _tintColor = color),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? AppColors.textPrimary
                              : AppColors.waveBorder,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: AppColors.textPrimary,
                            )
                          : null,
                    ),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 14),

              const Text(
                'Ikon',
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
                children: _categoryIconChoices.map((iconData) {
                  final selected = _icon == iconData;
                  return InkWell(
                    onTap: () => setState(() => _icon = iconData),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : AppColors.inputFill,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? AppColors.primaryBorder
                              : AppColors.waveBorder,
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        iconData,
                        size: 19,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 50,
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
                    onTap: _save,
                    child: const Center(
                      child: Text(
                        'Simpan Kategori',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              if (isEditing && !widget.existing!.isDefault) ...[
                const SizedBox(height: 10),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(
                      const _CategoryEditorResult(deleted: true),
                    ),
                    child: const Text(
                      'Hapus Kategori',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.alertCoral,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
