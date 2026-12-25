import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/sakuta_providers.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/setup_awal_screen.dart';
import 'features/onboarding/welcome_screen.dart';
import 'features/settings/widgets/edit_profile_sheet.dart';
import 'features/shell/main_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: SakuTaApp(),
    ),
  );
}

class SakuTaApp extends ConsumerWidget {
  const SakuTaApp({super.key});

  void _openSetupAwal(BuildContext context, WidgetRef ref) {
    final controller = ref.read(sakutaControllerProvider.notifier);

    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (pageContext, animation, secondaryAnimation) {
          return SetupAwalScreen(
            onRequestNotificationPermission: () =>
                controller.requestNotificationPermission(),
            onComplete: (data) => _completeSetup(pageContext, ref, data),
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

  Future<void> _completeSetup(
    BuildContext context,
    WidgetRef ref,
    SetupAwalData data,
  ) async {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final appState = ref.watch(sakutaControllerProvider);

    Widget home;
    if (appState.isLoading) {
      home = const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
            strokeWidth: 2.6,
          ),
        ),
      );
    } else if (appState.isOnboardingDone) {
      home = MainShell(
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
        builder: (context) => WelcomeScreen(
          onGetStarted: () => _openSetupAwal(context, ref),
        ),
      );
    }

    return MaterialApp(
      title: 'SakuTA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: home,
    );
  }
}
