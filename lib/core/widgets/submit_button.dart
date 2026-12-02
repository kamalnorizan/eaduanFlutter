import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../theme/app_colors.dart';

/// Butang hantar utama. Semasa [loading], butang dinyahaktifkan dan
/// memaparkan "Sedang Diproses…" untuk mengelakkan penghantaran berganda.
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: loading
          ? FilledButton.styleFrom(
              disabledBackgroundColor: AppColors.navy.withValues(alpha: 0.8),
              disabledForegroundColor: AppColors.white,
            )
          : null,
      child: loading
          ? const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.white,
                  ),
                ),
                SizedBox(width: 12),
                Flexible(
                  child: Text(
                    AppStrings.processing,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            )
          : Text(label, overflow: TextOverflow.ellipsis),
    );
  }
}
