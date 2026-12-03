import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Dipaparkan semasa token tersimpan disemak dengan `GET /api/v1/me`.
///
/// Menyambung splash natif (flutter_native_splash) tanpa lompatan: logo,
/// saiz (192 dp) dan latar navy yang sama, di tengah skrin penuh. Status
/// semakan diletakkan di bawah logo supaya logo tidak berganjak.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.error, this.onRetry});

  /// Logo yang sama dengan splash natif Android < 12.
  static const String logoAsset = AppAssets.sprLogo;
  static const double logoSize = 192;

  /// Mesej ralat (cth. tiada rangkaian). Null semasa menyemak.
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onNavy = AppColors.white.withValues(alpha: 0.85);

    final status = error == null
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.checkingSession,
                style: textTheme.bodyMedium?.copyWith(color: onNavy),
              ),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.sessionCheckFailed,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(color: AppColors.white),
              ),
              const SizedBox(height: 8),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: onNavy),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  minimumSize: const Size(160, AppTheme.buttonHeight),
                ),
                icon: const Icon(Icons.refresh),
                label: const Text(AppStrings.retry),
              ),
            ],
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.navy,
        body: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              const Center(
                child: Image(
                  image: AssetImage(logoAsset),
                  width: logoSize,
                  height: logoSize,
                  semanticLabel: AppStrings.launcherName,
                ),
              ),
              Positioned(
                top: constraints.maxHeight / 2 + logoSize / 2 + 8,
                left: 32,
                right: 32,
                child: status,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
