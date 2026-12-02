import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Warna lencana status aduan, diakses melalui
/// `Theme.of(context).extension<StatusColors>()!`.
///
/// Status API: `new`, `in_progress`, `resolved`.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.newFg,
    required this.newBg,
    required this.inProgressFg,
    required this.inProgressBg,
    required this.resolvedFg,
    required this.resolvedBg,
  });

  static const StatusColors light = StatusColors(
    newFg: AppColors.statusNew,
    newBg: AppColors.statusNewBg,
    inProgressFg: AppColors.statusInProgress,
    inProgressBg: AppColors.statusInProgressBg,
    resolvedFg: AppColors.statusResolved,
    resolvedBg: AppColors.statusResolvedBg,
  );

  final Color newFg;
  final Color newBg;
  final Color inProgressFg;
  final Color inProgressBg;
  final Color resolvedFg;
  final Color resolvedBg;

  /// Pulangkan (teks, latar) bagi nilai status daripada API.
  (Color fg, Color bg) forStatus(String status) => switch (status) {
    'in_progress' => (inProgressFg, inProgressBg),
    'resolved' => (resolvedFg, resolvedBg),
    _ => (newFg, newBg),
  };

  @override
  StatusColors copyWith({
    Color? newFg,
    Color? newBg,
    Color? inProgressFg,
    Color? inProgressBg,
    Color? resolvedFg,
    Color? resolvedBg,
  }) {
    return StatusColors(
      newFg: newFg ?? this.newFg,
      newBg: newBg ?? this.newBg,
      inProgressFg: inProgressFg ?? this.inProgressFg,
      inProgressBg: inProgressBg ?? this.inProgressBg,
      resolvedFg: resolvedFg ?? this.resolvedFg,
      resolvedBg: resolvedBg ?? this.resolvedBg,
    );
  }

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    return StatusColors(
      newFg: Color.lerp(newFg, other.newFg, t)!,
      newBg: Color.lerp(newBg, other.newBg, t)!,
      inProgressFg: Color.lerp(inProgressFg, other.inProgressFg, t)!,
      inProgressBg: Color.lerp(inProgressBg, other.inProgressBg, t)!,
      resolvedFg: Color.lerp(resolvedFg, other.resolvedFg, t)!,
      resolvedBg: Color.lerp(resolvedBg, other.resolvedBg, t)!,
    );
  }
}
