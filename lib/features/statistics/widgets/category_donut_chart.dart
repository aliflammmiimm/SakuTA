import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Data satu segmen kategori pada donut chart.
class CategoryChartSlice {
  const CategoryChartSlice({
    required this.name,
    required this.percent,
    required this.amount,
    required this.color,
  });

  final String name;
  final int percent;
  final int amount;
  final Color color;
}

/// Donut chart minimalis bergaya SakuTA dengan animasi sweep halus,
/// border tipis konsisten, dan dukungan *tap* untuk menyorot kategori.
class CategoryDonutChart extends StatelessWidget {
  const CategoryDonutChart({
    super.key,
    required this.slices,
    this.size = 114,
    this.strokeWidth = 22,
    this.selectedIndex,
    this.onSelectSlice,
  });

  final List<CategoryChartSlice> slices;
  final double size;
  final double strokeWidth;
  final int? selectedIndex;
  final ValueChanged<int?>? onSelectSlice;

  void _handleTap(TapUpDetails details) {
    if (onSelectSlice == null || slices.isEmpty) return;

    final center = Offset(size / 2, size / 2);
    final vector = details.localPosition - center;
    final distance = vector.distance;
    final outerRadius = size / 2;
    final innerRadius = outerRadius - strokeWidth;

    // Jika mengetuk bagian tengah donut, reset pilihan.
    if (distance < innerRadius - 4 || distance > outerRadius + 8) {
      onSelectSlice!(null);
      return;
    }

    // Konversi sudut ke searah jarum jam dimulai dari jam 12 (-pi/2).
    var angle = math.atan2(vector.dy, vector.dx) + (math.pi / 2);
    if (angle < 0) angle += 2 * math.pi;

    final total = slices.fold<int>(0, (sum, s) => sum + s.amount);
    if (total <= 0) return;

    var cursor = 0.0;
    for (var i = 0; i < slices.length; i++) {
      final sweep = (slices[i].amount / total) * 2 * math.pi;
      if (angle >= cursor && angle < cursor + sweep) {
        onSelectSlice!(selectedIndex == i ? null : i);
        return;
      }
      cursor += sweep;
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = selectedIndex != null &&
            selectedIndex! >= 0 &&
            selectedIndex! < slices.length
        ? slices[selectedIndex!]
        : null;

    return GestureDetector(
      onTapUp: _handleTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            TweenAnimationBuilder<double>(
              key: ValueKey(slices.map((s) => s.amount).join('-')),
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) {
                return CustomPaint(
                  size: Size.square(size),
                  painter: _DonutPainter(
                    slices: slices,
                    strokeWidth: strokeWidth,
                    progress: progress,
                    selectedIndex: selectedIndex,
                  ),
                );
              },
            ),
            // Teks di tengah lubang donut.
            Padding(
              padding: EdgeInsets.all(strokeWidth + 4),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: active != null
                    ? Column(
                        key: ValueKey(active.name),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${active.percent}%',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              height: 1.1,
                            ),
                          ),
                          Text(
                            active.name.split(' ').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        '${slices.length} Kat.',
                        key: ValueKey('count-${slices.length}'),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.slices,
    required this.strokeWidth,
    required this.progress,
    required this.selectedIndex,
  });

  final List<CategoryChartSlice> slices;
  final double strokeWidth;
  final double progress;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = (size.width / 2) - 1;
    final innerRadius = outerRadius - strokeWidth;
    final midRadius = (outerRadius + innerRadius) / 2;
    final rect = Rect.fromCircle(center: center, radius: midRadius);

    // Track lembut di belakang segmen selama animasi sweep.
    canvas.drawCircle(
      center,
      midRadius,
      Paint()
        ..color = AppColors.cashBadgeBg
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..isAntiAlias = true,
    );

    final total = slices.fold<int>(0, (sum, s) => sum + s.amount);
    if (total > 0) {
      var startAngle = -math.pi / 2;
      final totalSweepBudget = 2 * math.pi * progress;
      var consumed = 0.0;

      for (var i = 0; i < slices.length; i++) {
        final slice = slices[i];
        final fullSweep = (slice.amount / total) * 2 * math.pi;
        final remainingBudget = totalSweepBudget - consumed;
        if (remainingBudget <= 0) break;

        final sweep = math.min(fullSweep, remainingBudget);
        final isSelected = selectedIndex == i;
        final isDimmed = selectedIndex != null && !isSelected;

        canvas.drawArc(
          rect,
          startAngle,
          sweep,
          false,
          Paint()
            ..color = isDimmed
                ? slice.color.withValues(alpha: 0.35)
                : slice.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSelected ? strokeWidth + 3 : strokeWidth
            ..strokeCap = StrokeCap.butt
            ..isAntiAlias = true,
        );

        startAngle += fullSweep;
        consumed += fullSweep;
      }
    }

    // Ring border tipis luar & dalam agar rapi flat minimalist.
    final ringBorderPaint = Paint()
      ..color = AppColors.waveBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..isAntiAlias = true;

    canvas.drawCircle(center, outerRadius, ringBorderPaint);
    canvas.drawCircle(center, innerRadius, ringBorderPaint);
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.slices != slices ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
