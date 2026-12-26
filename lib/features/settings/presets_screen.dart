import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/wavy_divider.dart';
import '../../core/utils/formatters.dart';
import '../home/models/sample_transaction.dart';

/// Model preset pengeluaran tunai 1-tap (shared antara Pengaturan & Catat Tunai).
class QuickPresetItem {
  const QuickPresetItem({
    required this.id,
    required this.title,
    required this.chipLabel,
    required this.amount,
    required this.categoryName,
    required this.walletName,
    required this.icon,
    this.iconText,
  });

  final String id;
  final String title;
  final String chipLabel;
  final int amount;
  final String categoryName;
  final String walletName;
  final IconData icon;
  final String? iconText;

  QuickPresetItem copyWith({
    String? title,
    String? chipLabel,
    int? amount,
    String? categoryName,
    String? walletName,
    IconData? icon,
    String? iconText,
  }) {
    return QuickPresetItem(
      id: id,
      title: title ?? this.title,
      chipLabel: chipLabel ?? this.chipLabel,
      amount: amount ?? this.amount,
      categoryName: categoryName ?? this.categoryName,
      walletName: walletName ?? this.walletName,
      icon: icon ?? this.icon,
      iconText: iconText ?? this.iconText,
    );
  }
}

/// Menghasilkan label chip ringkas untuk `Catat Tunai Cepat`, misalnya `Parkir 2rb`.
String buildPresetChipLabel(String title, int amount) {
  final firstWord = title.trim().split(RegExp(r'\s+')).first;
  if (amount >= 1000 && amount % 1000 == 0) {
    return '$firstWord ${amount ~/ 1000}rb';
  }
  return '$firstWord Rp${formatThousands(amount)}';
}

/// Seed preset awal sesuai blueprint SakuTA.
List<QuickPresetItem> buildDefaultQuickPresets() {
  return const <QuickPresetItem>[
    QuickPresetItem(
      id: 'preset-1',
      title: 'Parkir Motor',
      chipLabel: 'Parkir 2rb',
      amount: 2000,
      categoryName: 'Transport',
      walletName: 'Tunai',
      icon: Icons.directions_bike_rounded,
      iconText: 'P',
    ),
    QuickPresetItem(
      id: 'preset-2',
      title: 'Air Galon',
      chipLabel: 'Galon 6rb',
      amount: 6000,
      categoryName: 'Kebutuhan Kos',
      walletName: 'Tunai',
      icon: Icons.water_drop_outlined,
    ),
    QuickPresetItem(
      id: 'preset-3',
      title: 'Print & Fotokopi',
      chipLabel: 'Print 3rb',
      amount: 3000,
      categoryName: 'Akademik',
      walletName: 'Tunai',
      icon: Icons.print_outlined,
    ),
    QuickPresetItem(
      id: 'preset-4',
      title: 'Es Teh',
      chipLabel: 'Es Teh 5rb',
      amount: 5000,
      categoryName: 'Makan & Minum',
      walletName: 'Tunai',
      icon: Icons.local_cafe_outlined,
    ),
  ];
}

const List<IconData> _presetIconChoices = <IconData>[
  Icons.directions_bike_rounded,
  Icons.water_drop_outlined,
  Icons.print_outlined,
  Icons.local_cafe_outlined,
  Icons.restaurant_rounded,
  Icons.shopping_bag_outlined,
  Icons.local_laundry_service_outlined,
  Icons.receipt_long_outlined,
];

const List<String> _walletChoices = <String>[
  'Tunai',
  'DANA',
  'GoPay',
  'ShopeePay',
  'BCA Mobile',
];

/// Sub-halaman **Kelola Preset 1-Tap** dari menu Pengaturan.
class PresetsScreen extends StatefulWidget {
  const PresetsScreen({
    super.key,
    required this.initialPresets,
    this.availableCategories,
    this.availableWallets,
    this.onPresetsChanged,
  });

  final List<QuickPresetItem> initialPresets;
  final List<QuickCategoryOption>? availableCategories;
  final List<String>? availableWallets;
  final ValueChanged<List<QuickPresetItem>>? onPresetsChanged;

  @override
  State<PresetsScreen> createState() => _PresetsScreenState();
}

class _PresetsScreenState extends State<PresetsScreen> {
  late List<QuickPresetItem> _presets;

  @override
  void initState() {
    super.initState();
    _presets = List<QuickPresetItem>.from(widget.initialPresets);
  }

  void _emitChange() {
    widget.onPresetsChanged?.call(List<QuickPresetItem>.unmodifiable(_presets));
  }

  void _deletePreset(String id) {
    setState(() {
      _presets.removeWhere((p) => p.id == id);
    });
    _emitChange();
  }

  Future<void> _openPresetSheet({QuickPresetItem? existing}) async {
    final saved = await showModalBottomSheet<QuickPresetItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
      builder: (_) => _PresetEditorSheet(
        existing: existing,
        availableCategories: widget.availableCategories,
        availableWallets: widget.availableWallets,
      ),
    );

    if (saved == null || !mounted) return;
    setState(() {
      if (existing != null) {
        final idx = _presets.indexWhere((p) => p.id == existing.id);
        if (idx != -1) _presets[idx] = saved;
      } else {
        _presets.add(saved);
      }
    });
    _emitChange();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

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
              // Header: tombol kembali bulat + judul di tengah.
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
                        'Kelola Preset 1-Tap',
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
                    const Text(
                      'Tekan 1 kali di menu Catat Tunai untuk langsung menyimpan pengeluaran rutinmu.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (_presets.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.inputFill,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border, width: 1),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.flash_on_outlined,
                              size: 28,
                              color: AppColors.textSecondary,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Belum ada preset 1-tap',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ..._presets.map(
                        (preset) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _PresetCard(
                            preset: preset,
                            onEdit: () => _openPresetSheet(existing: preset),
                            onDelete: () => _deletePreset(preset.id),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Tombol bawah + Tambah Preset Baru.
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
                      onTap: () => _openPresetSheet(),
                      splashColor:
                          AppColors.primaryTint.withValues(alpha: 0.45),
                      child: const Center(
                        child: Text(
                          '+ Tambah Preset Baru',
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

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.preset,
    required this.onEdit,
    required this.onDelete,
  });

  final QuickPresetItem preset;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.waveBorder,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.infoCardBlue,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.infoCardBorder,
                width: 1,
              ),
            ),
            child: Icon(
              preset.icon,
              size: 20,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  preset.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${preset.categoryName} • ${preset.walletName}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Rp${formatThousands(preset.amount)}',
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 34,
            height: 34,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: 'Edit',
              onPressed: onEdit,
              icon: const Icon(
                Icons.edit_outlined,
                size: 19,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          SizedBox(
            width: 34,
            height: 34,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: 'Hapus',
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 19,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetEditorSheet extends StatefulWidget {
  const _PresetEditorSheet({
    this.existing,
    this.availableCategories,
    this.availableWallets,
  });

  final QuickPresetItem? existing;
  final List<QuickCategoryOption>? availableCategories;
  final List<String>? availableWallets;

  @override
  State<_PresetEditorSheet> createState() => _PresetEditorSheetState();
}

class _PresetEditorSheetState extends State<_PresetEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late String _categoryName;
  late String _walletName;
  late IconData _icon;

  List<QuickCategoryOption> get _catChoices =>
      widget.availableCategories != null &&
              widget.availableCategories!.isNotEmpty
          ? widget.availableCategories!
          : defaultExpenseCategories;

  List<String> get _walletOptions =>
      widget.availableWallets != null && widget.availableWallets!.isNotEmpty
          ? widget.availableWallets!
          : _walletChoices;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _titleController = TextEditingController(text: item?.title ?? '');
    _amountController = TextEditingController(
      text: item != null ? 'Rp ${formatThousands(item.amount)}' : '',
    );
    _categoryName = item?.categoryName ?? _catChoices.first.name;
    _walletName = item?.walletName ?? _walletOptions.first;
    _icon = item?.icon ?? _presetIconChoices.first;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _save() {
    final title = _titleController.text.trim();
    final amount = parseRupiah(_amountController.text);
    if (title.isEmpty || amount == null || amount <= 0) return;

    final existing = widget.existing;
    final result = existing != null
        ? existing.copyWith(
            title: title,
            chipLabel: buildPresetChipLabel(title, amount),
            amount: amount,
            categoryName: _categoryName,
            walletName: _walletName,
            icon: _icon,
          )
        : QuickPresetItem(
            id: 'preset-${DateTime.now().microsecondsSinceEpoch}',
            title: title,
            chipLabel: buildPresetChipLabel(title, amount),
            amount: amount,
            categoryName: _categoryName,
            walletName: _walletName,
            icon: _icon,
          );

    Navigator.of(context).pop(result);
  }

  InputDecoration _pillDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13.5,
        color: Color(0xFF9A978F),
      ),
      filled: true,
      fillColor: AppColors.inputFill,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: const BorderSide(color: AppColors.waveBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                      widget.existing == null
                          ? 'Tambah Preset Baru'
                          : 'Edit Preset',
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

              const Text(
                'Nama Preset',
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
                  controller: _titleController,
                  textCapitalization: TextCapitalization.words,
                  decoration: _pillDecoration('Contoh: Parkir Motor'),
                ),
              ),
              const SizedBox(height: 14),

              const Text(
                'Nominal',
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
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [RupiahInputFormatter()],
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _pillDecoration('Contoh: Rp 2.000'),
                ),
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
                children: _presetIconChoices.map((iconData) {
                  final isSelected = _icon == iconData;
                  return InkWell(
                    onTap: () => setState(() => _icon = iconData),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.inputFill,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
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
              const SizedBox(height: 14),

              const Text(
                'Kategori',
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
                children: _catChoices.map((cat) {
                  final isSelected = _categoryName == cat.name;
                  return _SelectableChip(
                    label: cat.name,
                    selected: isSelected,
                    onTap: () => setState(() => _categoryName = cat.name),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 14),

              const Text(
                'Dompet',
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
                children: _walletOptions.map((wallet) {
                  return _SelectableChip(
                    label: wallet,
                    selected: _walletName == wallet,
                    onTap: () => setState(() => _walletName = wallet),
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
                        'Simpan Preset',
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
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectableChip extends StatelessWidget {
  const _SelectableChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.inputFill,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primaryBorder : AppColors.waveBorder,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
