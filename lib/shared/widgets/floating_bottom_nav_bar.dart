import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Bar navigasi bawah mengambang berbentuk pil khas SakuTA
/// dengan tombol `+` bulat biru pastel menonjol di tengah atas.
class FloatingBottomNavBar extends StatelessWidget {
  const FloatingBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTapTab,
    required this.onTapAdd,
  });

  final int currentIndex;
  final ValueChanged<int> onTapTab;
  final VoidCallback onTapAdd;

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, bottomSafe > 0 ? bottomSafe + 8 : 22),
      child: SizedBox(
        height: 66,
        child: Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            // Pil navigasi utama berwarna Dark Charcoal.
            Container(
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.textPrimary,
                borderRadius: BorderRadius.circular(999),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Expanded(
                    child: _NavIconButton(
                      icon: Icons.home_rounded,
                      outlinedIcon: Icons.home_outlined,
                      tooltip: 'Beranda',
                      isActive: currentIndex == 0,
                      onTap: () => onTapTab(0),
                    ),
                  ),
                  Expanded(
                    child: _NavIconButton(
                      icon: Icons.bar_chart_rounded,
                      outlinedIcon: Icons.bar_chart_rounded,
                      tooltip: 'Statistik',
                      isActive: currentIndex == 1,
                      onTap: () => onTapTab(1),
                    ),
                  ),
                  // Ruang kosong di tengah untuk tombol `+`.
                  const SizedBox(width: 64),
                  Expanded(
                    child: _NavIconButton(
                      icon: Icons.account_balance_wallet_rounded,
                      outlinedIcon: Icons.account_balance_wallet_outlined,
                      tooltip: 'Dompet',
                      isActive: currentIndex == 2,
                      onTap: () => onTapTab(2),
                    ),
                  ),
                  Expanded(
                    child: _NavIconButton(
                      icon: Icons.settings_rounded,
                      outlinedIcon: Icons.settings_outlined,
                      tooltip: 'Pengaturan',
                      isActive: currentIndex == 3,
                      onTap: () => onTapTab(3),
                    ),
                  ),
                ],
              ),
            ),

            // Tombol `+` bulat biru pastel dengan ring krem menonjol di tengah atas.
            Positioned(
              top: 0,
              child: SizedBox(
                width: 50,
                height: 50,
                child: Material(
                  color: AppColors.primary,
                  shape: const CircleBorder(
                    side: BorderSide(
                      color: AppColors.background,
                      width: 2.2,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onTapAdd,
                    splashColor: AppColors.primaryTint.withValues(alpha: 0.45),
                    child: const Center(
                      child: Icon(
                        Icons.add_rounded,
                        size: 27,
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
    );
  }
}

class _NavIconButton extends StatelessWidget {
  const _NavIconButton({
    required this.icon,
    required this.outlinedIcon,
    required this.tooltip,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final IconData outlinedIcon;
  final String tooltip;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 44,
          child: Center(
            child: AnimatedScale(
              scale: isActive ? 1.06 : 1.0,
              duration: const Duration(milliseconds: 160),
              child: Icon(
                isActive ? icon : outlinedIcon,
                size: 23,
                color: isActive
                    ? AppColors.infoCardBlue
                    : AppColors.navInactiveIcon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
