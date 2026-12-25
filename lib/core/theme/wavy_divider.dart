import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Garis pemisah tipis bergelombang yang dapat dipakai di bawah header.
class WavyDivider extends StatelessWidget {
  const WavyDivider({
    super.key,
    this.height = 18,
    this.amplitude = 6,
    this.color = AppColors.border,
    this.strokeWidth = 1.5,
    this.cycles = 1.0,
    this.phaseShift = 0.0,
    this.topFillColor,
    this.bottomFillColor,
  });

  final double height;
  final double amplitude;
  final Color color;
  final double strokeWidth;
  final double cycles;
  final double phaseShift;
  final Color? topFillColor;
  final Color? bottomFillColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: WavyDividerPainter(
          amplitude: amplitude,
          strokeColor: color,
          strokeWidth: strokeWidth,
          cycles: cycles,
          phaseShift: phaseShift,
          topFillColor: topFillColor,
          bottomFillColor: bottomFillColor,
        ),
      ),
    );
  }
}

/// Painter gelombang sinus halus yang digunakan oleh [WavyDivider] dan header.
class WavyDividerPainter extends CustomPainter {
  const WavyDividerPainter({
    this.amplitude = 6.5,
    this.strokeColor = AppColors.waveBorder,
    this.strokeWidth = 1.5,
    this.topFillColor,
    this.bottomFillColor,
    this.phaseShift = 0.0,
    this.cycles = 1.0,
    this.yFraction = 0.5,
  });

  final double amplitude;
  final Color strokeColor;
  final double strokeWidth;
  final Color? topFillColor;
  final Color? bottomFillColor;
  final double phaseShift;
  final double cycles;
  final double yFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final wavePath = buildWavePath(
      width: size.width,
      baseY: size.height * yFraction,
      amplitude: amplitude,
      cycles: cycles,
      phaseShift: phaseShift,
    );

    if (topFillColor != null) {
      final topPath = Path.from(wavePath)
        ..lineTo(size.width, 0)
        ..lineTo(0, 0)
        ..close();
      canvas.drawPath(
        topPath,
        Paint()
          ..color = topFillColor!
          ..style = PaintingStyle.fill,
      );
    }

    if (bottomFillColor != null) {
      final bottomPath = Path.from(wavePath)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        bottomPath,
        Paint()
          ..color = bottomFillColor!
          ..style = PaintingStyle.fill,
      );
    }

    if (strokeWidth > 0) {
      canvas.drawPath(
        wavePath,
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..isAntiAlias = true,
      );
    }
  }

  /// Membangun lintasan gelombang sinus halus dari kiri ke kanan.
  static Path buildWavePath({
    required double width,
    required double baseY,
    required double amplitude,
    double cycles = 1.0,
    double phaseShift = 0.0,
  }) {
    final path = Path();
    const segments = 120;
    for (var i = 0; i <= segments; i++) {
      final t = i / segments;
      final x = width * t;
      final y = baseY -
          math.sin((t * cycles * 2 * math.pi) + phaseShift) * amplitude;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant WavyDividerPainter oldDelegate) {
    return oldDelegate.amplitude != amplitude ||
        oldDelegate.strokeColor != strokeColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.topFillColor != topFillColor ||
        oldDelegate.bottomFillColor != bottomFillColor ||
        oldDelegate.phaseShift != phaseShift ||
        oldDelegate.cycles != cycles ||
        oldDelegate.yFraction != yFraction;
  }
}
