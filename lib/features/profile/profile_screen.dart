import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format.dart';
import '../complaints/widgets/complaint_widgets.dart';

/// Profil: maklumat akaun (daripada `GET /api/v1/me`) dan Log Keluar.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loggingOut = false;

  Future<void> _logout() async {
    if (_loggingOut) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.logoutConfirmTitle),
        content: const Text(AppStrings.logoutConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(AppStrings.logout),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _loggingOut = true);
    // Gate menggantikan shell dengan Log Masuk selepas sesi tamat.
    await AppScope.read(context).logout();
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.watch(context).user;
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            NavyHeader(
              title: AppStrings.profile,
              bottom: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.teal,
                    foregroundColor: AppColors.white,
                    child: Text(
                      user?.initials ?? '?',
                      style: textTheme.titleLarge?.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? '',
                          style: textTheme.titleLarge?.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                        Text(
                          user?.email ?? '',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(AppStrings.accountInfo, style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        _Row(
                          icon: Icons.person_outline,
                          label: AppStrings.fullName,
                          value: user?.name ?? '-',
                        ),
                        const Divider(indent: 56),
                        _Row(
                          icon: Icons.mail_outline,
                          label: AppStrings.email,
                          value: user?.email ?? '-',
                        ),
                        const Divider(indent: 56),
                        _Row(
                          icon: Icons.badge_outlined,
                          label: AppStrings.role,
                          value: user?.role == 'admin'
                              ? AppStrings.roleAdmin
                              : AppStrings.roleUser,
                        ),
                        if (user?.createdAt != null) ...[
                          const Divider(indent: 56),
                          _Row(
                            icon: Icons.event_outlined,
                            label: AppStrings.memberSince,
                            value: DateFormatMs.date(user!.createdAt!),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: _loggingOut ? null : _logout,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                    ),
                    icon: _loggingOut
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.logout),
                    label: Text(
                      _loggingOut ? AppStrings.processing : AppStrings.logout,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      leading: Icon(icon, color: AppColors.teal),
      title: Text(label, style: textTheme.bodySmall),
      subtitle: Text(value, style: textTheme.titleSmall),
    );
  }
}
