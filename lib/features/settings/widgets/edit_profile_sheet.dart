import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/wavy_divider.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/saku_date_picker_sheet.dart';

/// Data hasil pengeditan profil & siklus budget.
class ProfileBudgetData {
  const ProfileBudgetData({
    required this.nickname,
    required this.totalBudget,
    required this.startDate,
    required this.endDate,
  });

  final String nickname;
  final int totalBudget;
  final DateTime startDate;
  final DateTime endDate;
}

/// Modal Bottom Sheet untuk mengubah nama panggilan, total budget, dan periode siklus.
Future<ProfileBudgetData?> showEditProfileSheet({
  required BuildContext context,
  required ProfileBudgetData initialData,
}) {
  return showModalBottomSheet<ProfileBudgetData>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.textPrimary.withValues(alpha: 0.42),
    builder: (context) => _EditProfileSheet(initialData: initialData),
  );
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.initialData});

  final ProfileBudgetData initialData;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _budgetController;
  late DateTime _startDate;
  late DateTime _endDate;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialData.nickname);
    _budgetController = TextEditingController(
      text: 'Rp ${formatThousands(widget.initialData.totalBudget)}',
    );
    _startDate = widget.initialData.startDate;
    _endDate = widget.initialData.endDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();

    final picked = await showSakuDatePickerSheet(
      context: context,
      title: isStart ? 'Pilih Tanggal Mulai' : 'Pilih Tanggal Selesai',
      initialDate: isStart ? _startDate : _endDate,
      firstDate: isStart ? DateTime(now.year - 2) : _startDate,
      lastDate: DateTime(now.year + 5),
      rangeStart: isStart ? null : _startDate,
      rangeEnd: isStart ? _endDate : null,
    );

    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(picked)) _endDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  void _handleSave() {
    final nickname = _nameController.text.trim();
    final budget = parseRupiah(_budgetController.text);
    if (nickname.isEmpty || budget == null || budget <= 0) return;

    Navigator.of(context).pop(
      ProfileBudgetData(
        nickname: nickname,
        totalBudget: budget,
        startDate: _startDate,
        endDate: _endDate,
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

              // Header: Judul + tombol tutup bulat (X).
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Ubah Profil & Budget',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.2,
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
                'Nama Panggilan',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 7),
              SizedBox(
                height: 42,
                child: TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _pillInputDecoration('Contoh: Ali'),
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Total Budget Siklus',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 7),
              SizedBox(
                height: 42,
                child: TextField(
                  controller: _budgetController,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [RupiahInputFormatter()],
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _pillInputDecoration('Contoh: Rp 1.500.000'),
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Periode Siklus',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: _SheetDatePill(
                      label: formatShortIndoDate(_startDate),
                      onTap: () => _pickDate(isStart: true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SheetDatePill(
                      label: formatShortIndoDate(_endDate),
                      onTap: () => _pickDate(isStart: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Banner informasi perhitungan ulang jatah harian.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.infoCardBlue,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.infoCardBorder,
                    width: 1,
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Sisa jatah harianmu akan otomatis dihitung ulang setelah disimpan.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                          height: 1.32,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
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
                    onTap: _handleSave,
                    splashColor: AppColors.primaryTint.withValues(alpha: 0.45),
                    child: const Center(
                      child: Text(
                        'Simpan Perubahan',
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
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _pillInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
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
    );
  }
}

class _SheetDatePill extends StatelessWidget {
  const _SheetDatePill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Material(
        color: AppColors.inputFill,
        shape: const StadiumBorder(
          side: BorderSide(color: AppColors.waveBorder, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
