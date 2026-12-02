import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../complaints/complaint_list_controller.dart';
import '../complaints/complaint_list_screen.dart';
import '../complaints/data/complaint_models.dart';
import '../complaints/data/complaints_repository.dart';
import '../dashboard/dashboard_screen.dart';
import '../profile/profile_screen.dart';

/// Navigasi bawah: Utama, Aduan, Semak, Profil.
///
/// Aduan dan Semak menggunakan skrin [ComplaintListScreen] yang sama dengan
/// pengawal berasingan. Tab dibina secara malas (hanya apabila dibuka).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const int _home = 0;
  static const int _complaints = 1;
  static const int _search = 2;
  static const int _profile = 3;

  int _index = _home;
  final Set<int> _visited = {_home};

  late final ComplaintListController _complaintsController;
  late final ComplaintListController _searchController;
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _repository = AppScope.complaintsOf(context);
    _complaintsController = ComplaintListController(_repository);
    _searchController = ComplaintListController(_repository);
    _repository.revision.addListener(_onComplaintsChanged);
  }

  late final ComplaintsRepository _repository;

  /// Aduan baharu dihantar -> muat semula senarai yang sudah dibuka.
  void _onComplaintsChanged() {
    for (final c in [_complaintsController, _searchController]) {
      if (c.initialized) c.refresh();
    }
  }

  @override
  void dispose() {
    _repository.revision.removeListener(_onComplaintsChanged);
    _complaintsController.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (index != _search) _searchFocus.unfocus();
    setState(() {
      _index = index;
      _visited.add(index);
    });
    // Tab Semak: medan carian terus sedia untuk ditaip.
    if (index == _search) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocus.requestFocus();
      });
    }
  }

  void _openComplaints(ComplaintStatus? status) {
    _complaintsController.setStatus(status);
    _select(_complaints);
  }

  Widget _tab(int index) {
    if (!_visited.contains(index)) return const SizedBox.shrink();
    return switch (index) {
      _home => DashboardScreen(
        onOpenComplaints: _openComplaints,
        onOpenSearch: () => _select(_search),
      ),
      _complaints => ComplaintListScreen(
        controller: _complaintsController,
        title: AppStrings.myComplaints,
        subtitle: AppStrings.myComplaintsSubtitle,
      ),
      _search => ComplaintListScreen(
        controller: _searchController,
        title: AppStrings.searchComplaints,
        subtitle: AppStrings.searchComplaintsSubtitle,
        searchFocusNode: _searchFocus,
      ),
      _ => const ProfileScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Butang kembali Android: kembali ke Utama dahulu sebelum keluar.
      canPop: _index == _home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(_home);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [for (var i = 0; i <= _profile; i++) _tab(i)],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: AppStrings.navHome,
            ),
            NavigationDestination(
              icon: Icon(Icons.list_alt_outlined),
              selectedIcon: Icon(Icons.list_alt),
              label: AppStrings.navComplaints,
            ),
            NavigationDestination(
              icon: Icon(Icons.search),
              label: AppStrings.navSearch,
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: AppStrings.navProfile,
            ),
          ],
        ),
      ),
    );
  }
}
