import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/mascot_widget.dart';
import '../../core/theme/wavy_divider.dart';

/// Splash screen SakuTA yang ringan dan mulus (60/120 fps), menyambung alami
/// dari native Android 12+ Splash Screen (#FAF8F0 + halo biru pastel).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entryController;
  late final Animation<double> _mascotScale;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _textFade;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _mascotScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.0, 0.72, curve: Curves.easeOutCubic),
      ),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.18, 1.0, curve: Curves.easeOutCubic),
      ),
    );
    _textFade = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.18, 0.92, curve: Curves.easeOut),
    );

    // Mulai animasi setelah frame pertama selesai agar tidak berebut GPU/CPU
    // dengan inisialisasi font & native splash teardown.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _entryController.forward();
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                const Spacer(flex: 3),

                // Maskot dibungkus RepaintBoundary terpisah agar hanya scale
                // ringan tanpa full-screen saveLayer.
                ScaleTransition(
                  scale: _mascotScale,
                  child: RepaintBoundary(
                    child: Container(
                      width: 148,
                      height: 148,
                      decoration: BoxDecoration(
                        color: AppColors.infoCardBlue,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.infoCardBorder,
                          width: 1.4,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.textPrimary,
                              width: 2.0,
                            ),
                          ),
                          child: ClipOval(
                            child: OverflowBox(
                              minWidth: 0,
                              minHeight: 0,
                              maxWidth: 112 * 1.06,
                              maxHeight:
                                  (112 * 1.06) / MascotWidget.aspectRatio,
                              alignment: const Alignment(0, 0.42),
                              child: const MascotWidget(
                                width: 112 * 1.06,
                                mood: MascotMood.happy,
                                interactive: false,
                                followPointer: false,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                // Judul & garis gelombang masuk halus dari bawah.
                SlideTransition(
                  position: _textSlide,
                  child: FadeTransition(
                    opacity: _textFade,
                    child: const RepaintBoundary(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'SakuTA',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.4,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Teman Hemat Mahasiswa',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          SizedBox(height: 16),
                          SizedBox(
                            width: 120,
                            child: WavyDivider(
                              height: 10,
                              amplitude: 1.8,
                              cycles: 3.5,
                              strokeWidth: 1.4,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const Spacer(flex: 3),

                const RepaintBoundary(
                  child: _OfflineBadge(),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineBadge extends StatelessWidget {
  const _OfflineBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: AppColors.cashBadgeBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.waveBorder,
          width: 1,
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 13,
            color: AppColors.textSecondary,
          ),
          SizedBox(width: 6),
          Text(
            '100% Offline & Aman',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
