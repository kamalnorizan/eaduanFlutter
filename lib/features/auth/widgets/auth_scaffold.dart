import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Susun atur skrin auth: header navy, card putih bertindih dengan header,
/// dan footer di bawah. Seluruh kandungan boleh ditatal supaya borang
/// tidak terlindung apabila papan kekunci dibuka.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.header,
    required this.child,
    this.footer,
  });

  final Widget header;
  final Widget child;
  final Widget? footer;

  static const double _maxContentWidth = 480;
  static const double _cardOverlap = 56;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        // CustomScrollView (bukan IntrinsicHeight) supaya tinggi medan input
        // diukur tepat; hanya footer diletakkan di ruang yang berbaki.
        body: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ColoredBox(
                    color: AppColors.navy,
                    child: SafeArea(
                      bottom: false,
                      child: _constrain(
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                          child: header,
                        ),
                      ),
                    ),
                  ),
                  Stack(
                    children: [
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: _cardOverlap,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.navy,
                            borderRadius: BorderRadius.vertical(
                              bottom: Radius.circular(AppTheme.radiusXl),
                            ),
                          ),
                        ),
                      ),
                      _constrain(
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _AuthCard(child: child),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                    child: footer ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _constrain(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxContentWidth),
      child: child,
    ),
  );
}

class _AuthCard extends StatelessWidget {
  const _AuthCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    );
  }
}

/// Footer "teks + pautan teal", cth. "Belum mempunyai akaun? Daftar Sekarang".
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.text,
    required this.action,
    required this.onPressed,
  });

  final String text;
  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(text, style: Theme.of(context).textTheme.bodyMedium),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          child: Text(action),
        ),
      ],
    );
  }
}

/// Butang kembali berbucu bulat untuk digunakan di atas header navy.
class AuthBackButton extends StatelessWidget {
  const AuthBackButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: AppStrings.back,
      onPressed: onPressed,
      icon: const Icon(Icons.chevron_left),
      style: IconButton.styleFrom(
        foregroundColor: AppColors.white,
        backgroundColor: AppColors.white.withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
      ),
    );
  }
}
