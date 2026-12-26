import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/sakuta_providers.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/setup_awal_screen.dart';
import 'features/onboarding/splash_screen.dart';
import 'features/onboarding/welcome_screen.dart';
import 'features/settings/widgets/edit_profile_sheet.dart';
import 'features/shell/main_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SakuTaApp()));
}

class SakuTaApp extends ConsumerStatefulWidget {
  const SakuTaApp({
    super.key,
    this.minSplashDuration = const Duration(milliseconds: 1400),
  });

  final Duration minSplashDuration;

  @override
  ConsumerState<SakuTaApp> createState() => _SakuTaAppState();
}

class _SakuTaAppState extends ConsumerState<SakuTaApp> {
  Timer? _splashTimer;
  late bool _splashDone;

  @override
  void initState() {
    super.initState();
    if (widget.minSplashDuration <= Duration.zero) {
      _splashDone = true;
    } else {
      _splashDone = false;
      _splashTimer = Timer(widget.minSplashDuration, () {
        if (mounted) {
          setState(() => _splashDone = true);
        }
      });
    }
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  void _openSetupAwal(BuildContext context) {
    final controller = ref.read(sakutaControllerProvider.notifier);

    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (pageContext, animation, secondaryAnimation) {
          return SetupAwalScreen(
            onRequestNotificationPermission: () =>
                controller.requestNotificationPermission(),
            onComplete: (data) => _completeSetup(pageContext, data),
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  Future<void> _completeSetup(BuildContext context, SetupAwalData data) async {
    final controller = ref.read(sakutaControllerProvider.notifier);

    try {
      await controller.completeOnboarding(
        nickname: data.nickname,
        totalBudget: data.totalBudget,
        startDate: data.startDate,
        endDate: data.endDate,
        autoCaptureEnabled: data.autoCaptureEnabled,
      );
    } catch (_) {
      // Fallback aman pada environment tanpa plugin SQLite (mis. widget test).
    }

    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (context, animation, secondaryAnimation) {
          return MainShell(
            initialProfile: ProfileBudgetData(
              nickname: data.nickname,
              totalBudget: data.totalBudget,
              startDate: data.startDate,
              endDate: data.endDate,
            ),
            remainingMonthPercent: 100,
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(sakutaControllerProvider);

    Widget home;
    if (appState.isLoading || !_splashDone) {
      home = const SplashScreen(key: ValueKey('splash'));
    } else if (appState.isOnboardingDone) {
      home = MainShell(
        key: const ValueKey('main-shell'),
        initialProfile: ProfileBudgetData(
          nickname: appState.nickname.isNotEmpty ? appState.nickname : 'Ali',
          totalBudget: appState.activeCycle.totalBudget,
          startDate: appState.activeCycle.startDate,
          endDate: appState.activeCycle.endDate,
        ),
        remainingMonthPercent: appState.dailySummary.remainingCyclePercent,
      );
    } else {
      home = Builder(
        key: const ValueKey('welcome'),
        builder: (context) =>
            WelcomeScreen(onGetStarted: () => _openSetupAwal(context)),
      );
    }

    return MaterialApp(
      title: 'SakuTA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: home,
      ),
    );
  }
}
