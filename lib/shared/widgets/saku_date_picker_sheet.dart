import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/wavy_divider.dart';
import '../../core/utils/formatters.dart';

/// Menampilkan *modal bottom sheet* pemilih tanggal kustom bergaya SakuTA
/// dalam Bahasa Indonesia.
Future<DateTime?> showSakuDatePickerSheet({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  required String title,
  DateTime? rangeStart,
  DateTime? rangeEnd,
}) {
  final normalizedInitial = _dateOnly(initialDate);
  final normalizedFirst = _dateOnly(firstDate);
  final normalizedLast = _dateOnly(lastDate);

  final safeInitial = normalizedInitial.isBefore(normalizedFirst)
      ? normalizedFirst
      : (normalizedInitial.isAfter(normalizedLast)
          ? normalizedLast
          : normalizedInitial);

  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
    builder: (context) {
      return _SakuDatePickerSheet(
        title: title,
        initialDate: safeInitial,
        firstDate: normalizedFirst,
        lastDate: normalizedLast,
        rangeStart: rangeStart != null ? _dateOnly(rangeStart) : null,
        rangeEnd: rangeEnd != null ? _dateOnly(rangeEnd) : null,
      );
    },
  );
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _SakuDatePickerSheet extends StatefulWidget {
  const _SakuDatePickerSheet({
    required this.title,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    this.rangeStart,
    this.rangeEnd,
  });

  final String title;
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime? rangeStart;
  final DateTime? rangeEnd;

  @override
  State<_SakuDatePickerSheet> createState() => _SakuDatePickerSheetState();
}

class _SakuDatePickerSheetState extends State<_SakuDatePickerSheet> {
  late DateTime _selectedDate;
  late DateTime _displayedMonth;
  bool _pickingMonthYear = false;
  late int _yearCursor;

  late final DateTime _today = _dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    _displayedMonth = DateTime(widget.initialDate.year, widget.initialDate.month);
    _yearCursor = widget.initialDate.year;
  }

  bool get _canGoPrevMonth {
    final prev = DateTime(_displayedMonth.year, _displayedMonth.month - 1);
    final firstMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    return !prev.isBefore(firstMonth);
  }

  bool get _canGoNextMonth {
    final next = DateTime(_displayedMonth.year, _displayedMonth.month + 1);
    final lastMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    return !next.isAfter(lastMonth);
  }

  bool _isDateSelectable(DateTime date) {
    return !date.isBefore(widget.firstDate) && !date.isAfter(widget.lastDate);
  }

  bool _isInPreviewRange(DateTime date) {
    final start = widget.rangeStart;
    final end = widget.rangeEnd;
    if (start != null && end == null) {
      return !date.isBefore(start) && !date.isAfter(_selectedDate) &&
          !start.isAfter(_selectedDate);
    }
    if (start == null && end != null) {
      return !date.isBefore(_selectedDate) && !date.isAfter(end) &&
          !_selectedDate.isAfter(end);
    }
    return false;
  }

  void _changeMonth(int delta) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + delta,
      );
    });
  }

  void _toggleMonthYearPicker() {
    setState(() {
      _yearCursor = _displayedMonth.year;
      _pickingMonthYear = !_pickingMonthYear;
    });
  }

  void _selectMonth(int month) {
    final target = DateTime(_yearCursor, month);
    final firstMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    final lastMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    if (target.isBefore(firstMonth) || target.isAfter(lastMonth)) return;

    setState(() {
      _displayedMonth = target;
      _pickingMonthYear = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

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
          padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
          // Drag handle minimalis.
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.waveBorder,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 16),

          // Header judul & pratinjau tanggal terpilih.
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.infoCardBorder,
                    width: 1,
                  ),
                ),
                child: Text(
                  formatIndoDayDateYear(_selectedDate),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          const WavyDivider(
            height: 10,
            amplitude: 1.8,
            cycles: 5.0,
            strokeWidth: 1.2,
            color: AppColors.waveBorder,
          ),
          const SizedBox(height: 14),

          // Navigasi Bulan & Tahun.
          _buildNavigationHeader(),
          const SizedBox(height: 14),

          // Isi kalender / pemilih bulan cepat.
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: _pickingMonthYear
                ? _buildMonthYearGrid()
                : _buildCalendarGrid(),
          ),

          const SizedBox(height: 18),

          // Tombol aksi bawah (Batal & Pilih).
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: Material(
                    color: AppColors.inputFill,
                    shape: const StadiumBorder(
                      side: BorderSide(
                        color: AppColors.waveBorder,
                        width: 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      child: const Center(
                        child: Text(
                          'Batal',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 46,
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
                      onTap: () => Navigator.of(context).pop(_selectedDate),
                      splashColor: AppColors.primaryTint.withValues(alpha: 0.45),
                      child: const Center(
                        child: Text(
                          'Pilih',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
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

  Widget _buildNavigationHeader() {
    if (_pickingMonthYear) {
      final canPrevYear = _yearCursor > widget.firstDate.year;
      final canNextYear = _yearCursor < widget.lastDate.year;

      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _CircleArrowButton(
            icon: Icons.chevron_left_rounded,
            enabled: canPrevYear,
            onTap: () => setState(() => _yearCursor--),
          ),
          InkWell(
            onTap: _toggleMonthYearPicker,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$_yearCursor',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_up_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          _CircleArrowButton(
            icon: Icons.chevron_right_rounded,
            enabled: canNextYear,
            onTap: () => setState(() => _yearCursor++),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _CircleArrowButton(
          icon: Icons.chevron_left_rounded,
          enabled: _canGoPrevMonth,
          onTap: () => _changeMonth(-1),
        ),
        InkWell(
          onTap: _toggleMonthYearPicker,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatFullIndoMonthYear(_displayedMonth),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        _CircleArrowButton(
          icon: Icons.chevron_right_rounded,
          enabled: _canGoNextMonth,
          onTap: () => _changeMonth(1),
        ),
      ],
    );
  }

  Widget _buildMonthYearGrid() {
    final firstMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    final lastMonth = DateTime(widget.lastDate.year, widget.lastDate.month);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 12,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.35,
      ),
      itemBuilder: (context, index) {
        final month = index + 1;
        final candidate = DateTime(_yearCursor, month);
        final isDisabled =
            candidate.isBefore(firstMonth) || candidate.isAfter(lastMonth);
        final isActive = _displayedMonth.year == _yearCursor &&
            _displayedMonth.month == month;

        return Material(
          color: isActive
              ? AppColors.primary
              : (isDisabled ? Colors.transparent : AppColors.inputFill),
          shape: StadiumBorder(
            side: BorderSide(
              color: isActive
                  ? AppColors.primaryBorder
                  : (isDisabled ? Colors.transparent : AppColors.border),
              width: 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: isDisabled ? null : () => _selectMonth(month),
            child: Center(
              child: Text(
                shortIndoMonths[index],
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: isDisabled
                      ? const Color(0xFFC4C0B6)
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCalendarGrid() {
    final firstOfMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month, 1);
    final daysInMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    final leadingEmpty = firstOfMonth.weekday - 1; // Senin = 0.
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Baris nama hari Bahasa Indonesia.
        Row(
          children: shortIndoWeekdays
              .map(
                (day) => Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        day,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        ),

        // Baris tanggal tetap ringkas (`40px` per baris) di semua ukuran layar.
        ...List.generate(totalCells ~/ 7, (weekIndex) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: weekIndex == (totalCells ~/ 7) - 1 ? 0 : 4,
            ),
            child: Row(
              children: List.generate(7, (dayOffset) {
                final index = weekIndex * 7 + dayOffset;
                final dayNumber = index - leadingEmpty + 1;
                if (dayNumber < 1 || dayNumber > daysInMonth) {
                  return const Expanded(child: SizedBox(height: 40));
                }

                final date = DateTime(
                  _displayedMonth.year,
                  _displayedMonth.month,
                  dayNumber,
                );
                final isSelectable = _isDateSelectable(date);
                final isSelected = _isSameDay(date, _selectedDate);
                final isToday = _isSameDay(date, _today);
                final isAnchor = (widget.rangeStart != null &&
                        _isSameDay(date, widget.rangeStart!)) ||
                    (widget.rangeEnd != null &&
                        _isSameDay(date, widget.rangeEnd!));
                final inRange = _isInPreviewRange(date);

                Color fillColor = Colors.transparent;
                BoxBorder? border;
                Color textColor = AppColors.textPrimary;
                FontWeight fontWeight = FontWeight.w500;

                if (isSelected) {
                  fillColor = AppColors.primary;
                  border = Border.all(color: AppColors.primaryBorder, width: 1);
                  fontWeight = FontWeight.w700;
                } else if (isAnchor) {
                  fillColor = AppColors.infoCardBlue;
                  border = Border.all(color: AppColors.primary, width: 1);
                  fontWeight = FontWeight.w600;
                } else if (inRange) {
                  fillColor = AppColors.primaryTint;
                } else if (isToday) {
                  border = Border.all(color: AppColors.primary, width: 1.4);
                  fontWeight = FontWeight.w700;
                }

                if (!isSelectable) {
                  textColor = const Color(0xFFC4C0B6);
                  fontWeight = FontWeight.w400;
                }

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: isSelectable
                        ? () => setState(() => _selectedDate = date)
                        : null,
                    child: SizedBox(
                      height: 40,
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: fillColor,
                            shape: BoxShape.circle,
                            border: border,
                          ),
                          child: Center(
                            child: Text(
                              '$dayNumber',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: fontWeight,
                                color: textColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ],
    );
  }
}

class _CircleArrowButton extends StatelessWidget {
  const _CircleArrowButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: Material(
        color: AppColors.inputFill,
        shape: CircleBorder(
          side: BorderSide(
            color: enabled
                ? AppColors.waveBorder
                : AppColors.border.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Icon(
            icon,
            size: 20,
            color: enabled
                ? AppColors.textPrimary
                : const Color(0xFFC4C0B6),
          ),
        ),
      ),
    );
  }
}
