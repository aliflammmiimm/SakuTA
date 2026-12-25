import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Toggle switch flat minimalist berbentuk pil khas SakuTA.
class SakuToggleSwitch extends StatelessWidget {
  const SakuToggleSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = AppColors.primary,
    this.activeBorderColor = AppColors.primaryBorder,
    this.inactiveColor = AppColors.alertPillBg,
    this.inactiveBorderColor = AppColors.waveBorder,
    this.width = 48,
    this.height = 28,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;
  final Color activeBorderColor;
  final Color inactiveColor;
  final Color inactiveBorderColor;
  final double width;
  final double height;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final thumbSize = height - 6;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? () => onChanged(!value) : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1.0 : 0.45,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: width,
          height: height,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            color: value ? activeColor : inactiveColor,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: value ? activeBorderColor : inactiveBorderColor,
              width: 1,
            ),
          ),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: thumbSize,
            height: thumbSize,
            decoration: BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
              border: Border.all(
                color: value
                    ? activeBorderColor.withValues(alpha: 0.35)
                    : inactiveBorderColor.withValues(alpha: 0.55),
                width: 0.6,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
