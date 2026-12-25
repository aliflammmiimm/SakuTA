import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/mascot_widget.dart';

/// Halaman Welcome Screen (Onboarding 1) SakuTA.
///
/// Mengikuti desain referensi secara presisi:
/// - Header biru slate (`#6E8CA8`) dengan batas gelombang halus (`#D5D0C0`)
/// - Logo tipografi `SakuTA` berwarna krem hangat
/// - Maskot SakuTA mengintip tepat di garis gelombang
/// - Tombol pil `"Mulai Sekarang"` (`#7BA3C4`) dan keterangan `"100% Offline & Aman"`
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    this.onGetStarted,
  });

  final VoidCallback? onGetStarted;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;

            // Proporsi mengacu pada artboard referensi 390 x 884.
            final waveY = height * 0.520;
            final mascotWidth = (width * 0.628).clamp(180.0, 290.0);
            final mascotHeight = mascotWidth / MascotWidget.aspectRatio;
            final mascotTop = waveY - (mascotHeight * 0.712);

            final horizontalPadding = (width * 0.115).clamp(24.0, 64.0);
            final logoTop = (height * 0.088).clamp(48.0, 96.0);
            final bottomCaptionPadding = (height * 0.062).clamp(28.0, 60.0);

            return Stack(
              fit: StackFit.expand,
              children: [
                // Latar dua warna dengan pemisah gelombang halus.
                CustomPaint(
                  painter: _WelcomeBackgroundPainter(waveY: waveY),
                ),

                // Maskot SakuTA berada di atas garis gelombang.
                Positioned(
                  top: mascotTop,
                  left: (width - mascotWidth) / 2,
                  child: MascotWidget(
                    width: mascotWidth,
                    mood: MascotMood.happy,
                  ),
                ),

                // Logo judul SakuTA di area atas.
                Positioned(
                  top: logoTop,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Text(
                      'SakuTA',
                      style: TextStyle(
                        fontSize: (width * 0.082).clamp(28.0, 36.0),
                        fontWeight: FontWeight.w800,
                        color: AppColors.background,
                        letterSpacing: 0.2,
                        height: 1.15,
                      ),
                    ),
                  ),
                ),

                // Tombol CTA & keterangan offline di area bawah.
                Positioned(
                  left: horizontalPadding,
                  right: horizontalPadding,
                  bottom: bottomCaptionPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
                            onTap: onGetStarted,
                            splashColor:
                                AppColors.primaryTint.withValues(alpha: 0.45),
                            highlightColor:
                                AppColors.primaryBorder.withValues(alpha: 0.2),
                            child: const Center(
                              child: Text(
                                'Mulai Sekarang',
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
                      const SizedBox(height: 20),
                      const Text(
                        '100% Offline & Aman',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WelcomeBackgroundPainter extends CustomPainter {
  const _WelcomeBackgroundPainter({required this.waveY});

  final double waveY;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final wavePath = Path()
      ..moveTo(0, waveY)
      ..cubicTo(
        w * 0.16,
        waveY - 22,
        w * 0.84,
        waveY + 22,
        w,
        waveY + 1.5,
      );

    // Bagian atas biru slate.
    final topPath = Path.from(wavePath)
      ..lineTo(w, 0)
      ..lineTo(0, 0)
      ..close();

    canvas.drawPath(
      topPath,
      Paint()
        ..color = AppColors.welcomeHeaderBlue
        ..style = PaintingStyle.fill,
    );

    // Bagian bawah krem hangat.
    final bottomPath = Path.from(wavePath)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      bottomPath,
      Paint()
        ..color = AppColors.background
        ..style = PaintingStyle.fill,
    );

    // Garis pemisah tipis sepanjang gelombang.
    canvas.drawPath(
      wavePath,
      Paint()
        ..color = AppColors.waveBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _WelcomeBackgroundPainter oldDelegate) {
    return oldDelegate.waveY != waveY;
  }
}
