import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/state_views.dart';
import 'data/complaint_models.dart';
import 'edit_complaint_screen.dart';
import 'widgets/complaint_widgets.dart';

/// Butiran Aduan: `GET /api/v1/complaints/{complaint_uuid}`.
class ComplaintDetailScreen extends StatefulWidget {
  const ComplaintDetailScreen({super.key, required this.uuid});

  final String uuid;

  @override
  State<ComplaintDetailScreen> createState() => _ComplaintDetailScreenState();
}

class _ComplaintDetailScreenState extends State<ComplaintDetailScreen> {
  ComplaintDetail? _detail;
  ApiException? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await AppScope.complaintsOf(context).detail(widget.uuid);
      if (mounted) setState(() => _detail = detail);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Buka borang kemaskini (status `new` sahaja). Selepas berjaya atau
  /// 403 (status berubah), Butiran dimuat semula; Papan Pemuka dan
  /// Aduan Saya dimuat semula melalui `ComplaintsRepository.revision`.
  Future<void> _edit(ComplaintDetail detail) async {
    final outcome = await Navigator.of(context).push<ComplaintEditOutcome>(
      MaterialPageRoute(builder: (_) => EditComplaintScreen(complaint: detail)),
    );
    if (outcome == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await _load();
    if (outcome == ComplaintEditOutcome.locked) {
      // Senarai juga mungkin memaparkan status lama.
      if (mounted) AppScope.complaintsOf(context).notifyChanged();
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            outcome == ComplaintEditOutcome.saved
                ? AppStrings.complaintUpdated
                : AppStrings.complaintLocked,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    Widget body;
    if (detail == null && _loading) {
      body = const LoadingView();
    } else if (detail == null) {
      body = ErrorView(
        message: _error?.message ?? AppStrings.errorGeneric,
        onRetry: _load,
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: _DetailContent(
          detail: detail,
          onEdit: detail.status == ComplaintStatus.newStatus
              ? () => _edit(detail)
              : null,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.complaintDetail)),
      body: body,
    );
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.detail, this.onEdit});

  final ComplaintDetail detail;

  /// Tidak null hanya apabila status `new`.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: StatusBadge(status: detail.status),
        ),
        const SizedBox(height: 10),
        Text(detail.title, style: textTheme.titleLarge),
        if (onEdit != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onEdit,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.teal,
              side: const BorderSide(color: AppColors.teal),
              minimumSize: const Size.fromHeight(44),
            ),
            icon: const Icon(Icons.edit_outlined),
            label: const Text(AppStrings.editComplaint),
          ),
        ],
        const SizedBox(height: 16),
        _Section(
          child: Column(
            children: [
              _InfoRow(
                icon: categoryIcon(detail.category?.name),
                label: AppStrings.category,
                value: detail.category?.name ?? '-',
              ),
              if (detail.location != null)
                _InfoRow(
                  icon: Icons.place_outlined,
                  label: AppStrings.location,
                  value: detail.location!,
                ),
              _InfoRow(
                icon: Icons.event_outlined,
                label: AppStrings.submittedAt,
                value: DateFormatMs.dateTime(detail.createdAt),
              ),
              if (detail.updatedAt != null &&
                  detail.updatedAt != detail.createdAt)
                _InfoRow(
                  icon: Icons.update,
                  label: AppStrings.updatedAt,
                  value: DateFormatMs.dateTime(detail.updatedAt!),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionTitle(AppStrings.description),
        _Section(
          child: Text(
            detail.description,
            style: textTheme.bodyLarge?.copyWith(height: 1.45),
          ),
        ),
        const SizedBox(height: 20),
        _SectionTitle('${AppStrings.images} (${detail.images.length})'),
        detail.images.isEmpty
            ? _Section(
                child: Text(AppStrings.noImages, style: textTheme.bodyMedium),
              )
            : _ImageStrip(images: detail.images),
        const SizedBox(height: 20),
        _SectionTitle('${AppStrings.responses} (${detail.responses.length})'),
        if (detail.responses.isEmpty)
          _Section(
            child: Text(AppStrings.noResponses, style: textTheme.bodyMedium),
          )
        else
          for (final r in detail.responses) _ResponseTile(response: r),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.tealLight,
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Icon(icon, size: 20, color: AppColors.teal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(value, style: textTheme.titleSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageStrip extends StatelessWidget {
  const _ImageStrip({required this.images});

  final List<ComplaintImage> images;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) => Semantics(
          button: true,
          label: AppStrings.imageOf(index + 1, images.length),
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) =>
                    _ImageViewer(images: images, initialIndex: index),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              child: SizedBox(
                width: 140,
                child: _NetworkImage(url: images[index].url, fit: BoxFit.cover),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gambar URL bertandatangan (tiada token diperlukan). URL tamat selepas
/// 30 minit (403) -> tarik ke bawah untuk mendapatkan URL baharu.
class _NetworkImage extends StatelessWidget {
  const _NetworkImage({required this.url, required this.fit});

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: fit,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const ColoredBox(
              color: AppColors.background,
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            ),
      errorBuilder: (context, _, _) => Tooltip(
        message: AppStrings.reloadImages,
        child: ColoredBox(
          color: AppColors.background,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppStrings.imageFailed,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageViewer extends StatefulWidget {
  const _ImageViewer({required this.images, required this.initialIndex});

  final List<ComplaintImage> images;
  final int initialIndex;

  @override
  State<_ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<_ImageViewer> {
  late int _index = widget.initialIndex;
  late final PageController _pageController = PageController(
    initialPage: widget.initialIndex,
  );

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(
          tooltip: AppStrings.closeImage,
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(AppStrings.imageOf(_index + 1, widget.images.length)),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.images.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (_, i) => InteractiveViewer(
          maxScale: 4,
          child: Center(
            child: _NetworkImage(
              url: widget.images[i].url,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}

class _ResponseTile extends StatelessWidget {
  const _ResponseTile({required this.response});

  final ComplaintResponse response;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final initial = response.responderName.isEmpty
        ? '?'
        : response.responderName[0].toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.navy,
                foregroundColor: AppColors.white,
                child: Text(initial),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            response.responderName,
                            style: textTheme.titleSmall,
                          ),
                        ),
                        if (response.createdAt != null)
                          Text(
                            DateFormatMs.dateTime(response.createdAt!),
                            style: textTheme.bodySmall,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      response.message,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
