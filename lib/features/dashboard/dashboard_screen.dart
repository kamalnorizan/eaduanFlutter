import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/state_views.dart';
import '../complaints/complaint_list_screen.dart';
import '../complaints/data/complaint_models.dart';
import '../complaints/data/complaints_repository.dart';
import '../complaints/new_complaint/new_complaint_screen.dart';
import '../complaints/widgets/complaint_widgets.dart';

/// Papan Pemuka (tab Utama), ikut susun atur mockup.
///
/// - Nama pengguna daripada `GET /api/v1/me` (sesi).
/// - Ringkasan Aduan: `meta.total` bagi `GET /complaints` setiap status.
/// - Aduan Terkini: `GET /complaints?per_page=3`.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenComplaints,
    required this.onOpenSearch,
  });

  /// Buka tab Aduan (dengan penapis status jika diberi).
  final ValueChanged<ComplaintStatus?> onOpenComplaints;

  /// Buka tab Semak.
  final VoidCallback onOpenSearch;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const _recentCount = 3;

  ComplaintCounts? _counts;
  ApiException? _countsError;
  bool _countsLoading = true;

  List<ComplaintSummary>? _recent;
  ApiException? _recentError;
  bool _recentLoading = true;

  late final ComplaintsRepository _repository = AppScope.complaintsOf(context);

  @override
  void initState() {
    super.initState();
    _loadCounts();
    _loadRecent();
    // Muat semula apabila aduan baharu dihantar.
    _repository.revision.addListener(_onComplaintsChanged);
  }

  @override
  void dispose() {
    _repository.revision.removeListener(_onComplaintsChanged);
    super.dispose();
  }

  void _onComplaintsChanged() {
    if (!mounted) return;
    _loadCounts();
    _loadRecent();
  }

  void _openNewComplaint() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const NewComplaintScreen()));

  Future<void> _refreshAll() async {
    await Future.wait([_loadCounts(), _loadRecent(), _refreshUser()]);
  }

  Future<void> _refreshUser() async {
    try {
      await AppScope.read(context).refreshUser();
    } on ApiException {
      // Nama sedia ada dikekalkan; 401 sudah dikendalikan oleh sesi.
    }
  }

  Future<void> _loadCounts() async {
    setState(() {
      _countsLoading = true;
      _countsError = null;
    });
    try {
      final counts = await AppScope.complaintsOf(context).counts();
      if (mounted) setState(() => _counts = counts);
    } on ApiException catch (e) {
      if (mounted) setState(() => _countsError = e);
    } finally {
      if (mounted) setState(() => _countsLoading = false);
    }
  }

  Future<void> _loadRecent() async {
    setState(() {
      _recentLoading = true;
      _recentError = null;
    });
    try {
      final page = await AppScope.complaintsOf(
        context,
      ).list(perPage: _recentCount);
      if (mounted) setState(() => _recent = page.items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _recentError = e);
    } finally {
      if (mounted) setState(() => _recentLoading = false);
    }
  }

  void _showNotAvailable(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.watch(context).user;
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: _refreshAll,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    // Latar navy di belakang header dan separuh atas kad.
                    const Positioned.fill(
                      bottom: 90,
                      child: ColoredBox(color: AppColors.navy),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(
                          initials: user?.initials ?? '?',
                          name: user?.name ?? '',
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _SummaryCard(
                            counts: _counts,
                            loading: _countsLoading,
                            error: _countsError,
                            onRetry: _loadCounts,
                            onSeeAll: () => widget.onOpenComplaints(null),
                            onStatus: widget.onOpenComplaints,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                sliver: SliverList.list(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _openNewComplaint,
                      icon: const Icon(Icons.add),
                      label: const Text(AppStrings.submitNewComplaint),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _Shortcut(
                            icon: Icons.search,
                            label: AppStrings.shortcutCheckStatus,
                            onTap: widget.onOpenSearch,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Shortcut(
                            icon: Icons.description_outlined,
                            label: AppStrings.shortcutMyComplaints,
                            onTap: () => widget.onOpenComplaints(null),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Shortcut(
                            icon: Icons.help_outline,
                            label: AppStrings.shortcutHelp,
                            onTap: () =>
                                _showNotAvailable(AppStrings.helpNotAvailable),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppStrings.recentComplaints,
                            style: textTheme.titleMedium,
                          ),
                        ),
                        TextButton(
                          onPressed: () => widget.onOpenComplaints(null),
                          child: const Text(AppStrings.seeAll),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ..._buildRecent(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRecent() {
    if (_recentLoading && _recent == null) {
      return const [SizedBox(height: 160, child: LoadingView())];
    }
    if (_recentError != null) {
      return [ErrorView(message: _recentError!.message, onRetry: _loadRecent)];
    }
    final recent = _recent ?? const [];
    if (recent.isEmpty) {
      return const [
        EmptyView(
          icon: Icons.inbox_outlined,
          title: AppStrings.noRecentComplaints,
        ),
      ];
    }
    return [
      for (final c in recent)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ComplaintCard(
            complaint: c,
            onTap: () => openComplaintDetail(context, c),
          ),
        ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.initials, required this.name});

  final String initials;
  final String name;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppColors.teal,
              foregroundColor: AppColors.white,
              child: Text(
                initials,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.greeting(DateTime.now()),
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.white,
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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.counts,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onSeeAll,
    required this.onStatus,
  });

  final ComplaintCounts? counts;
  final bool loading;
  final ApiException? error;
  final VoidCallback onRetry;
  final VoidCallback onSeeAll;
  final ValueChanged<ComplaintStatus?> onStatus;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final statusColors = Theme.of(context).extension<StatusColors>()!;

    Widget tile(
      String label,
      int? value,
      Color fg,
      Color bg,
      VoidCallback tap,
    ) => Expanded(
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          onTap: value == null ? null : tap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Column(
              children: [
                loading && value == null
                    ? SizedBox(
                        height: 30,
                        child: Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: fg,
                            ),
                          ),
                        ),
                      )
                    : Text(
                        value?.toString() ?? '–',
                        style: textTheme.headlineSmall?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final (newFg, newBg) = statusColors.forStatus('new');
    final (ipFg, ipBg) = statusColors.forStatus('in_progress');
    final (rsFg, rsBg) = statusColors.forStatus('resolved');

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
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.complaintSummary,
                    style: textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: onSeeAll,
                  child: const Text(AppStrings.seeAll),
                ),
              ],
            ),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  tile(
                    AppStrings.summaryTotal,
                    counts?.total,
                    AppColors.navy,
                    AppColors.background,
                    () => onStatus(null),
                  ),
                  const SizedBox(width: 8),
                  tile(
                    ComplaintStatus.newStatus.label,
                    counts?.newCount,
                    newFg,
                    newBg,
                    () => onStatus(ComplaintStatus.newStatus),
                  ),
                  const SizedBox(width: 8),
                  tile(
                    ComplaintStatus.inProgress.label,
                    counts?.inProgress,
                    ipFg,
                    ipBg,
                    () => onStatus(ComplaintStatus.inProgress),
                  ),
                  const SizedBox(width: 8),
                  tile(
                    ComplaintStatus.resolved.label,
                    counts?.resolved,
                    rsFg,
                    rsBg,
                    () => onStatus(ComplaintStatus.resolved),
                  ),
                ],
              ),
            ),
            if (error != null && !loading) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${AppStrings.summaryUnavailable} ${error!.message}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text(AppStrings.retry),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.tealLight,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(icon, color: AppColors.teal),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
