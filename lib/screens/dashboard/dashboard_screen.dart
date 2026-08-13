// ============================================================================
// screens/dashboard/dashboard_screen.dart
// ----------------------------------------------------------------------------
// Dashboard: item-wise and custody-wise summary counts computed live from the
// `assets` table. We stream all assets and group client-side, which is
// simpler to explain and maintain for a small team than SQL aggregation
// endpoints.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_routes.dart';
import '../../constants.dart';
import '../../models/asset.dart';
import '../../providers/asset_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _tab = 0; // 0 = item-wise, 1 = custody-wise

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('RSPN Asset Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'Missing Items',
            onPressed: () => AppNavigator.to(context, AppRoutes.missingItems),
          ),
          IconButton(
            icon: const Icon(Icons.shield_outlined),
            tooltip: 'For Insurance',
            onPressed: () => AppNavigator.to(context, AppRoutes.insurance),
          ),
          IconButton(
            icon: const Icon(Icons.gavel),
            tooltip: 'For Auction',
            onPressed: () => AppNavigator.to(context, AppRoutes.auction),
          ),
        ],
      ),
      body: StreamBuilder<List<Asset>>(
        stream: assets.streamAssets(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snapshot.data!;
          return _buildContent(list);
        },
      ),
    );
  }

  Widget _buildContent(List<Asset> assets) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary cards
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                label: 'Total Assets',
                value: '${assets.length}',
                icon: Icons.dataset_outlined,
                color: const Color(0xFF005dac),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryCard(
                label: 'Categories',
                value: '${_categoryCount(assets)}',
                icon: Icons.category_outlined,
                color: const Color(0xFF00685C),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Quick access chips
        const SizedBox(height: 8),

        // Tabs
        DefaultTabController(
          length: 2,
          child: Column(
            children: [
              TabBar(
                onTap: (i) => setState(() => _tab = i),
                tabs: const [
                  Tab(text: 'Item-Wise'),
                  Tab(text: 'Custody-Wise'),
                ],
              ),
              const SizedBox(height: 8),
              if (_tab == 0)
                _buildItemWise(assets)
              else
                _buildCustodyWise(assets),
            ],
          ),
        ),
      ],
    );
  }

  // -- Item-wise summary ----------------------------------------------------
  Widget _buildItemWise(List<Asset> assets) {
    final byType = <String, int>{};
    for (final a in assets) {
      byType[a.typeOfItem] = (byType[a.typeOfItem] ?? 0) + 1;
    }
    final sorted = byType.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final max = sorted.isEmpty ? 1 : sorted.first.value;

    return Column(
      children: [
        for (final e in sorted)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 120,
                  child: Text(
                    e.key,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 40,
                  child: Text(
                    '${e.value}',
                    textAlign: TextAlign.right,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: max == 0 ? 0 : e.value / max,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFe0e2ea),
                      color: const Color(0xFF005dac),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // -- Custody-wise summary -------------------------------------------------
  Widget _buildCustodyWise(List<Asset> assets) {
    final byCustody = <String, int>{};
    for (final a in assets) {
      byCustody[a.custody] = (byCustody[a.custody] ?? 0) + 1;
    }
    final sorted = byCustody.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final lost = assets.where((a) => a.status == AssetStatus.lost).length;
    final auctioned = assets
        .where((a) => a.status == AssetStatus.auctioned)
        .length;
    final unverified = assets.where((a) => !a.verified).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final e in sorted)
              _CustodyCard(name: e.key, count: e.value),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Special Status',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _StatusBadge(
              label: 'Lost: $lost',
              icon: Icons.help_outline,
              color: const Color(0xFFBA1A1A),
            ),
            _StatusBadge(
              label: 'Auctioned: $auctioned',
              icon: Icons.gavel,
              color: const Color(0xFF00685C),
            ),
            _StatusBadge(
              label: 'Not Verified: $unverified',
              icon: Icons.pending_actions,
              color: const Color(0xFF717783),
            ),
          ],
        ),
      ],
    );
  }

  /// Counts distinct item types (matches the rows in the Item-Wise tab).
  int _categoryCount(List<Asset> assets) {
    return assets.map((a) => a.typeOfItem).where((t) => t.isNotEmpty).toSet().length;
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: const Color(0xFF414752)),
                const SizedBox(width: 8),
                Text(label, style: Theme.of(context).textTheme.labelMedium),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustodyCard extends StatelessWidget {
  final String name;
  final int count;

  const _CustodyCard({required this.name, required this.count});

  @override
  Widget build(BuildContext context) {
    final label = name.trim().isEmpty ? 'Unassigned' : name;
    return Card(
      child: SizedBox(
        width: 150,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF414752),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$count',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _StatusBadge({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
