import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import 'data/complaint_models.dart';
import 'data/complaints_repository.dart';

/// Keadaan senarai Aduan Saya: penapis, pagination (page/per_page)
/// dan keadaan memuat/ralat.
class ComplaintListController extends ChangeNotifier {
  ComplaintListController(
    this._repository, {
    this.perPage = ComplaintsRepository.defaultPerPage,
    this.searchDebounce = const Duration(milliseconds: 400),
  });

  final ComplaintsRepository _repository;
  final int perPage;
  final Duration searchDebounce;

  // Penapis
  String _search = '';
  ComplaintStatus? _status;
  ComplaintCategory? _category;
  String get search => _search;
  ComplaintStatus? get status => _status;
  ComplaintCategory? get category => _category;
  bool get hasFilters =>
      _search.trim().isNotEmpty || _status != null || _category != null;

  // Data
  final List<ComplaintSummary> _items = [];
  List<ComplaintSummary> get items => List.unmodifiable(_items);
  PageMeta? _meta;
  PageMeta? get meta => _meta;
  bool get hasMore => _meta?.hasMore ?? false;

  // Keadaan
  bool _loading = false; // muatan halaman pertama
  bool _loadingMore = false;
  ApiException? _error; // ralat halaman pertama
  ApiException? _loadMoreError;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  ApiException? get error => _error;
  ApiException? get loadMoreError => _loadMoreError;
  bool get initialized => _meta != null || _error != null || _loading;

  int _generation = 0; // abaikan respons lapuk selepas penapis berubah
  Timer? _debounce;
  bool _disposed = false;

  /// Muat halaman pertama dengan penapis semasa.
  Future<void> refresh() async {
    _debounce?.cancel();
    final generation = ++_generation;
    _loading = true;
    _error = null;
    _loadMoreError = null;
    _notify();
    try {
      final page = await _fetch(1);
      if (generation != _generation) return;
      _items
        ..clear()
        ..addAll(page.items);
      _meta = page.meta;
    } on ApiException catch (e) {
      if (generation != _generation) return;
      _items.clear();
      _meta = null;
      _error = e;
    } finally {
      if (generation == _generation) {
        _loading = false;
        _notify();
      }
    }
  }

  /// Muat halaman seterusnya (skrol tanpa had).
  Future<void> loadMore() async {
    if (_loading || _loadingMore || !hasMore) return;
    final generation = _generation;
    _loadingMore = true;
    _loadMoreError = null;
    _notify();
    try {
      final page = await _fetch(_meta!.currentPage + 1);
      if (generation != _generation) return;
      final known = _items.map((c) => c.uuid).toSet();
      _items.addAll(page.items.where((c) => !known.contains(c.uuid)));
      _meta = page.meta;
    } on ApiException catch (e) {
      if (generation != _generation) return;
      _loadMoreError = e;
    } finally {
      if (generation == _generation) {
        _loadingMore = false;
        _notify();
      }
    }
  }

  /// Carian tajuk dengan debounce supaya tidak menghantar setiap ketukan.
  void setSearch(String value) {
    if (value == _search) return;
    _search = value;
    _debounce?.cancel();
    _debounce = Timer(searchDebounce, refresh);
    _notify();
  }

  void setStatus(ComplaintStatus? status) {
    if (status == _status) return;
    _status = status;
    refresh();
  }

  void setCategory(ComplaintCategory? category) {
    if (category == _category) return;
    _category = category;
    refresh();
  }

  void clearFilters() {
    _search = '';
    _status = null;
    _category = null;
    refresh();
  }

  Future<ComplaintPage> _fetch(int page) => _repository.list(
    page: page,
    perPage: perPage,
    status: _status,
    categoryUuid: _category?.uuid,
    search: _search,
  );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
