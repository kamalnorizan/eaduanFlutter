import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import 'complaint_detail_screen.dart';
import 'complaint_list_controller.dart';
import 'data/complaint_models.dart';
import 'widgets/complaint_widgets.dart';

/// Aduan Saya: `GET /api/v1/complaints` dengan carian tajuk, penapis status
/// dan kategori, serta pagination (page/per_page) melalui skrol.
///
/// Digunakan semula untuk tab Semak ([searchFocusNode] diberi fokus).
class ComplaintListScreen extends StatefulWidget {
  const ComplaintListScreen({
    super.key,
    required this.controller,
    required this.title,
    required this.subtitle,
    this.searchFocusNode,
  });

  final ComplaintListController controller;
  final String title;
  final String subtitle;
  final FocusNode? searchFocusNode;

  @override
  State<ComplaintListScreen> createState() => _ComplaintListScreenState();
}

class _ComplaintListScreenState extends State<ComplaintListScreen> {
  late final TextEditingController _searchController = TextEditingController(
    text: widget.controller.search,
  );

  ComplaintListController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncSearchField);
    if (!_controller.initialized) _controller.refresh();
  }

  @override
  void dispose() {
    _controller.removeListener(_syncSearchField);
    _searchController.dispose();
    super.dispose();
  }

  // Kekalkan medan carian selari jika penapis dikosongkan dari luar.
  void _syncSearchField() {
    if (_searchController.text != _controller.search) {
      _searchController.text = _controller.search;
    }
  }

  Future<void> _pickCategory() async {
    final choice = await showModalBottomSheet<_CategoryChoice>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _CategorySheet(selected: _controller.category),
    );
    if (choice != null) _controller.setCategory(choice.category);
  }

  void _openDetail(ComplaintSummary complaint) =>
      openComplaintDetail(context, complaint);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NavyHeader(
                title: widget.title,
                subtitle: widget.subtitle,
                bottom: _SearchField(
                  controller: _searchController,
                  focusNode: widget.searchFocusNode,
                  onChanged: _controller.setSearch,
                  onSubmitted: (_) => _controller.refresh(),
                  onClear: () {
                    _searchController.clear();
                    _controller.setSearch('');
                  },
                ),
              ),
              _FilterBar(
                status: _controller.status,
                category: _controller.category,
                onStatus: _controller.setStatus,
                onCategory: _pickCategory,
                onClearCategory: () => _controller.setCategory(null),
              ),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final c = _controller;

    Widget fill(Widget child) => RefreshIndicator(
      onRefresh: c.refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
      ),
    );

    if (c.loading && c.items.isEmpty) return const LoadingView();
    if (c.error != null) {
      return fill(ErrorView(message: c.error!.message, onRetry: c.refresh));
    }
    if (c.items.isEmpty) {
      return fill(
        c.hasFilters
            ? EmptyView(
                icon: Icons.search_off,
                title: AppStrings.emptyFiltered,
                message: AppStrings.emptyFilteredMessage,
                action: OutlinedButton(
                  onPressed: c.clearFilters,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(180, 48),
                  ),
                  child: const Text(AppStrings.clearFilters),
                ),
              )
            : const EmptyView(
                icon: Icons.inbox_outlined,
                title: AppStrings.emptyComplaints,
                message: AppStrings.emptyComplaintsMessage,
              ),
      );
    }

    final showFooter = c.hasMore || c.loadingMore || c.loadMoreError != null;
    return RefreshIndicator(
      onRefresh: c.refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: c.items.length + 1 + (showFooter ? 1 : 0),
        separatorBuilder: (_, index) => SizedBox(height: index == 0 ? 8 : 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Text(
              AppStrings.resultCount(c.meta?.total ?? c.items.length),
              style: Theme.of(context).textTheme.bodySmall,
            );
          }
          final i = index - 1;
          if (i < c.items.length) {
            final complaint = c.items[i];
            return ComplaintCard(
              key: ValueKey(complaint.uuid),
              complaint: complaint,
              onTap: () => _openDetail(complaint),
            );
          }
          return _LoadMoreFooter(
            error: c.loadMoreError,
            loading: c.loadingMore,
            onLoadMore: c.loadMore,
          );
        },
      ),
    );
  }
}

/// Buka Butiran Aduan (digunakan oleh Aduan Saya dan Aduan Terkini).
Future<void> openComplaintDetail(
  BuildContext context,
  ComplaintSummary complaint,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ComplaintDetailScreen(uuid: complaint.uuid),
    ),
  );
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    this.focusNode,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: AppStrings.searchHint,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: AppStrings.clearSearch,
                  icon: const Icon(Icons.close),
                  onPressed: onClear,
                ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.status,
    required this.category,
    required this.onStatus,
    required this.onCategory,
    required this.onClearCategory,
  });

  final ComplaintStatus? status;
  final ComplaintCategory? category;
  final ValueChanged<ComplaintStatus?> onStatus;
  final VoidCallback onCategory;
  final VoidCallback onClearCategory;

  @override
  Widget build(BuildContext context) {
    Widget statusChip(String label, ComplaintStatus? value) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: status == value,
        showCheckmark: false,
        selectedColor: AppColors.teal,
        labelStyle: TextStyle(
          color: status == value ? AppColors.white : AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(
          color: status == value ? AppColors.teal : AppColors.border,
        ),
        onSelected: (_) => onStatus(value),
      ),
    );

    // Cip status ditatal mendatar; penapis kategori sentiasa kelihatan
    // di kanan supaya tidak tersembunyi pada skrin sempit.
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 20),
              child: Row(
                children: [
                  statusChip(AppStrings.filterAll, null),
                  for (final s in ComplaintStatus.values)
                    statusChip(s.label, s),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 150),
            child: category == null
                ? ActionChip(
                    avatar: const Icon(Icons.filter_list, size: 18),
                    label: const Text(AppStrings.filterCategory),
                    side: const BorderSide(color: AppColors.border),
                    onPressed: onCategory,
                  )
                : InputChip(
                    label: Text(
                      category!.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: true,
                    showCheckmark: false,
                    selectedColor: AppColors.tealLight,
                    onPressed: onCategory,
                    onDeleted: onClearCategory,
                    deleteButtonTooltipMessage: AppStrings.allCategories,
                  ),
          ),
        ],
      ),
    );
  }
}

class _LoadMoreFooter extends StatefulWidget {
  const _LoadMoreFooter({
    required this.error,
    required this.loading,
    required this.onLoadMore,
  });

  final ApiException? error;
  final bool loading;
  final VoidCallback onLoadMore;

  @override
  State<_LoadMoreFooter> createState() => _LoadMoreFooterState();
}

class _LoadMoreFooterState extends State<_LoadMoreFooter> {
  @override
  void initState() {
    super.initState();
    // Footer dibina apabila hampir kelihatan -> muat halaman seterusnya.
    if (widget.error == null && !widget.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onLoadMore();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Text(
              AppStrings.loadMoreFailed,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            TextButton.icon(
              onPressed: widget.onLoadMore,
              icon: const Icon(Icons.refresh),
              label: const Text(AppStrings.retry),
            ),
          ],
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}

/// Bungkus pilihan supaya "Semua kategori" (null) berbeza daripada batal.
class _CategoryChoice {
  const _CategoryChoice(this.category);
  final ComplaintCategory? category;
}

/// Pilihan kategori daripada `GET /api/v1/categories`.
class _CategorySheet extends StatefulWidget {
  const _CategorySheet({required this.selected});

  final ComplaintCategory? selected;

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  List<ComplaintCategory>? _categories;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    setState(() => _error = null);
    try {
      final categories = await AppScope.complaintsOf(
        context,
      ).categories(refresh: refresh);
      if (mounted) setState(() => _categories = categories);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget body;
    if (_error != null) {
      body = ErrorView(
        message: '${AppStrings.categoriesFailed} ${_error!.message}',
        onRetry: () => _load(refresh: true),
      );
    } else if (_categories == null) {
      body = const LoadingView();
    } else {
      Widget tile(String label, ComplaintCategory? value) {
        final selected = widget.selected == value;
        return ListTile(
          leading: Icon(
            value == null ? Icons.apps : categoryIcon(value.name),
            color: AppColors.teal,
          ),
          title: Text(label),
          subtitle: value?.description == null
              ? null
              : Text(
                  value!.description!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
          trailing: selected
              ? const Icon(Icons.check_circle, color: AppColors.teal)
              : null,
          selected: selected,
          onTap: () => Navigator.pop(context, _CategoryChoice(value)),
        );
      }

      body = ListView(
        shrinkWrap: true,
        children: [
          tile(AppStrings.allCategories, null),
          for (final c in _categories!) tile(c.name, c),
        ],
      );
    }

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                AppStrings.chooseCategory,
                style: textTheme.titleLarge,
              ),
            ),
            Flexible(child: body),
          ],
        ),
      ),
    );
  }
}
