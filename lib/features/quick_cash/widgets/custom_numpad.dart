import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';

/// Custom numeric keypad 4×3 flat minimalist untuk input tunai cepat (< 5 detik).
class CustomNumpad extends StatelessWidget {
  const CustomNumpad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onClearAll,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onClearAll;

  static const List<List<String>> _rows = <List<String>>[
    <String>['1', '2', '3'],
    <String>['4', '5', '6'],
    <String>['7', '8', '9'],
    <String>['000', '0', 'BACKSPACE'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(_rows.length, (rowIndex) {
        final row = _rows[rowIndex];
        return Padding(
          padding: EdgeInsets.only(bottom: rowIndex == _rows.length - 1 ? 0 : 9),
          child: Row(
            children: List.generate(row.length, (colIndex) {
              final token = row[colIndex];
              final isBackspace = token == 'BACKSPACE';

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: colIndex == row.length - 1 ? 0 : 9,
                  ),
                  child: _NumpadKeyButton(
                    label: isBackspace ? null : token,
                    isBackspace: isBackspace,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      if (isBackspace) {
                        onBackspace();
                      } else {
                        onDigit(token);
                      }
                    },
                    onLongPress: isBackspace && onClearAll != null
                        ? () {
                            HapticFeedback.mediumImpact();
                            onClearAll!();
                          }
                        : null,
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }
}

class _NumpadKeyButton extends StatelessWidget {
  const _NumpadKeyButton({
    this.label,
    this.isBackspace = false,
    required this.onTap,
    this.onLongPress,
  });

  final String? label;
  final bool isBackspace;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Material(
        color: AppColors.inputFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(
            color: AppColors.waveBorder,
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          splashColor: AppColors.primaryTint.withValues(alpha: 0.45),
          highlightColor: AppColors.primaryTint.withValues(alpha: 0.25),
          child: Center(
            child: isBackspace
                ? const Icon(
                    Icons.backspace_outlined,
                    size: 20,
                    color: AppColors.textPrimary,
                  )
                : Text(
                    label!,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
