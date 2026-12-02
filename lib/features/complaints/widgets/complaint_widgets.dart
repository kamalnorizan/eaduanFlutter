import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/utils/date_format.dart';
import '../data/complaint_models.dart';

/// Lencana status: Baharu / Dalam Tindakan / Selesai.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final ComplaintStatus status;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = Theme.of(
      context,
    ).extension<StatusColors>()!.forStatus(status.apiValue);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Ikon mengikut nama kategori API.
IconData categoryIcon(String? categoryName) {
  final name = categoryName?.toLowerCase() ?? '';
  if (name.contains('lampu')) return Icons.lightbulb_outline;
  if (name.contains('jalan')) return Icons.warning_amber_rounded;
  if (name.contains('sampah')) return Icons.delete_outline;
  if (name.contains('air')) return Icons.water_drop_outlined;
  if (name.contains('longkang') || name.contains('parit')) {
    return Icons.waves_outlined;
  }
  if (name.contains('kemudahan')) return Icons.park_outlined;
  return Icons.report_outlined;
}

/// Kad aduan seperti senarai "Aduan Terkini" dalam mockup.
class ComplaintCard extends StatelessWidget {
  const ComplaintCard({super.key, required this.complaint, this.onTap});

  final ComplaintSummary complaint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (fg, bg) = Theme.of(
      context,
    ).extension<StatusColors>()!.forStatus(complaint.status.apiValue);
    final subtitle = [
      if (complaint.category != null) complaint.category!.name,
      DateFormatMs.short(complaint.createdAt),
    ].join(' · ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(categoryIcon(complaint.category?.name), color: fg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      complaint.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status: complaint.status),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bekas header navy untuk skrin tab (Aduan Saya, Semak, Profil).
class NavyHeader extends StatelessWidget {
  const NavyHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppTheme.radiusXl),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: textTheme.headlineSmall?.copyWith(
                  color: AppColors.white,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
              if (bottom != null) ...[const SizedBox(height: 16), bottom!],
            ],
          ),
        ),
      ),
    );
  }
}
