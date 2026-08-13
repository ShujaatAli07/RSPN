// ============================================================================
// screens/shell/app_shell.dart
// ----------------------------------------------------------------------------
// The main app scaffold. It hosts the three primary tabs (Dashboard, Assets,
// Verification/Audit) in a bottom nav bar (mobile) or a side nav
// (desktop/tablet), matching the HTML mockups. Sub-screens (asset detail,
// add/edit, custody transfer, auction, insurance, missing items) are pushed
// on top of this shell via named routes.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_routes.dart';
import '../../providers/auth_provider.dart';
import '../dashboard/dashboard_screen.dart';
import '../assets/asset_list_screen.dart';
import '../verification/verification_screen.dart';

/// The main shell with the three primary tabs.
class AppShell extends StatefulWidget {
  /// The tab to show initially (0=Dashboard, 1=Assets, 2=Verification).
  final int initialTab;

  const AppShell({super.key, this.initialTab = 0});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab;
  }

  // The three primary tab screens.
  static final List<Widget> _tabs = [
    DashboardScreen(),
    AssetListScreen(),
    VerificationScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 768;

    return Scaffold(
      body: Row(
        children: [
          if (isDesktop) _buildSideNav(context),
          Expanded(
            child: IndexedStack(index: _currentIndex, children: _tabs),
          ),
        ],
      ),
      bottomNavigationBar: isDesktop ? null : _buildBottomNav(context),
      floatingActionButton: _buildFab(context),
    );
  }

  /// Mobile bottom navigation (3 tabs).
  Widget _buildBottomNav(BuildContext context) {
    return NavigationBar(
      selectedIndex: _currentIndex,
      onDestinationSelected: (i) => setState(() => _currentIndex = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        NavigationDestination(
          icon: Icon(Icons.list_alt_outlined),
          selectedIcon: Icon(Icons.list_alt),
          label: 'Assets',
        ),
        NavigationDestination(
          icon: Icon(Icons.qr_code_scanner_outlined),
          selectedIcon: Icon(Icons.qr_code_scanner),
          label: 'Audit',
        ),
      ],
    );
  }

  /// Desktop / tablet side navigation.
  Widget _buildSideNav(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final items = [
      (Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
      (Icons.list_alt_outlined, Icons.list_alt, 'Assets'),
      (Icons.qr_code_scanner_outlined, Icons.qr_code_scanner, 'Audit'),
    ];
    return Material(
      color: const Color(0xFFf9f9ff),
      child: SizedBox(
        width: 240,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Brand header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.inventory_2, color: Color(0xFF005dac)),
                    const SizedBox(width: 8),
                    Text(
                      'RSPN Asset\nManagement',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: const Color(0xFF005dac),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Nav items
              for (var i = 0; i < items.length; i++)
                ListTile(
                  leading: Icon(
                    _currentIndex == i ? items[i].$2 : items[i].$1,
                    color: _currentIndex == i
                        ? const Color(0xFF005dac)
                        : const Color(0xFF414752),
                  ),
                  title: Text(items[i].$3),
                  selected: _currentIndex == i,
                  selectedColor: const Color(0xFF005dac),
                  selectedTileColor: const Color(0xFFe0e8f5),
                  iconColor: const Color(0xFF414752),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  onTap: () => setState(() => _currentIndex = i),
                ),
              const Spacer(),
              // Sign out
              Padding(
                padding: const EdgeInsets.all(8),
                child: ListTile(
                  leading: const Icon(Icons.logout),
                  title: Text(auth.profile?.name ?? 'Sign out'),
                  subtitle: Text(auth.profile?.role ?? ''),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  onTap: () => auth.signOut(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Floating action button: Add Asset (only for users who can edit).
  Widget _buildFab(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.canEdit) return const SizedBox.shrink();
    return FloatingActionButton(
      onPressed: () => AppNavigator.to(context, AppRoutes.assetForm),
      backgroundColor: const Color(0xFF1976D2),
      foregroundColor: Colors.white,
      child: const Icon(Icons.add),
    );
  }
}
