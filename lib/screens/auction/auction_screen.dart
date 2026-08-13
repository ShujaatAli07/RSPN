// ============================================================================
// screens/auction/auction_screen.dart
// ----------------------------------------------------------------------------
// Auction Management: three tabs (Pending Auction / Auctioned / Removed).
// Each tab streams assets whose `status` matches one of the three auction
// states. From Pending, the user can Confirm (→ auctioned) or Remove
// (→ removed_from_auction).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants.dart';
import '../../models/asset.dart';
import '../../providers/asset_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';

class AuctionScreen extends StatefulWidget {
  const AuctionScreen({super.key});

  @override
  State<AuctionScreen> createState() => _AuctionScreenState();
}

class _AuctionScreenState extends State<AuctionScreen> {
  int _tab = 0;

  static const _tabs = [
    (label: 'Pending Auction', status: AssetStatus.pendingAuction),
    (label: 'Auctioned', status: AssetStatus.auctioned),
    (label: 'Removed', status: AssetStatus.removedFromAuction),
  ];

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetProvider>();
    final auth = context.watch<AuthProvider>();
    final status = _tabs[_tab].status;

    return Scaffold(
      appBar: AppBar(title: const Text('Auction Management')),
      body: Column(
        children: [
          // Tab bar
          DefaultTabController(
            length: _tabs.length,
            child: TabBar(
              onTap: (i) => setState(() => _tab = i),
              tabs: [for (final t in _tabs) Tab(text: t.label)],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Asset>>(
              stream: assets.streamAuctionAssets(status),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final list = snapshot.data!;
                if (list.isEmpty) {
                  return const EmptyState(message: 'No assets in this tab');
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.2,
                  ),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final asset = list[i];
                    return _AuctionCard(
                      asset: asset,
                      status: status,
                      canEdit: auth.canEdit,
                      onConfirm: () => _setStatus(
                        context,
                        assets,
                        asset,
                        AssetStatus.auctioned,
                      ),
                      onRemove: () => _setStatus(
                        context,
                        assets,
                        asset,
                        AssetStatus.removedFromAuction,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _setStatus(
    BuildContext context,
    AssetProvider assets,
    Asset asset,
    String newStatus,
  ) async {
    final ok = await assets.setStatus(asset.id, newStatus);
    if (ok || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Update failed: ${assets.error ?? 'Unknown error'}'),
      ),
    );
  }
}

class _AuctionCard extends StatelessWidget {
  final Asset asset;
  final String status;
  final bool canEdit;
  final VoidCallback onConfirm;
  final VoidCallback onRemove;

  const _AuctionCard({
    required this.asset,
    required this.status,
    required this.canEdit,
    required this.onConfirm,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isPending = status == AssetStatus.pendingAuction;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFe6e8f0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.inventory_2,
                    color: Color(0xFF414752),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        asset.itemName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        '${asset.category} · ${asset.inventoryCode}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            StatusChip(status: status),
            if (isPending) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: canEdit ? onRemove : null,
                      child: const Text('Remove'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: canEdit ? onConfirm : null,
                      child: const Text('Confirm'),
                    ),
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
