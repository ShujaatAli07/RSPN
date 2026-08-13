// ============================================================================
// screens/missing/missing_items_screen.dart
// ----------------------------------------------------------------------------
// Missing Items: assets with status == "lost". Shows a warning banner, cards
// with last-known holder/location, and quick actions (Found, Add Note).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants.dart';
import '../../models/asset.dart';
import '../../providers/asset_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';

class MissingItemsScreen extends StatelessWidget {
  const MissingItemsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Missing Items')),
      body: StreamBuilder<List<Asset>>(
        stream: assets.streamMissingItems(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Warning banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0x1AFFDAD6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFBA1A1A).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning, color: Color(0xFFBA1A1A)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${list.length} assets currently marked Lost/Untraceable. These require immediate field verification.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                const EmptyState(
                  message: 'No missing items',
                  icon: Icons.check_circle_outline,
                )
              else
                for (final asset in list)
                  _MissingCard(asset: asset, canEdit: auth.canEdit),
            ],
          );
        },
      ),
    );
  }
}

class _MissingCard extends StatelessWidget {
  final Asset asset;
  final bool canEdit;

  const _MissingCard({required this.asset, required this.canEdit});

  @override
  Widget build(BuildContext context) {
    final assets = context.read<AssetProvider>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFe6e8f0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.laptop_mac, color: Color(0xFF414752)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        asset.itemName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        asset.inventoryCode,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const StatusChip(status: AssetStatus.lost),
              ],
            ),
            const SizedBox(height: 12),
            _InfoRow(
              icon: Icons.work_outline,
              label: 'Project',
              value: asset.project,
            ),
            _InfoRow(
              icon: Icons.person_outline,
              label: 'Last Known Holder',
              value: asset.custody,
            ),
            _InfoRow(
              icon: Icons.location_on_outlined,
              label: 'Last Known Location',
              value: asset.location,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.note_add_outlined),
                    label: const Text('Add Note'),
                    onPressed: canEdit
                        ? () => _addNote(context, assets)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check),
                    label: const Text('Found'),
                    onPressed: canEdit ? () => _markFound(context, assets) : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markFound(BuildContext context, AssetProvider assets) async {
    final ok = await assets.setStatus(asset.id, AssetStatus.active);
    if (ok || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Update failed: ${assets.error ?? 'Unknown error'}')),
    );
  }

  Future<void> _addNote(BuildContext context, AssetProvider assets) async {
    final noteController = TextEditingController(text: asset.remarks);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Note'),
        content: TextField(
          controller: noteController,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Remarks'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final ok = await assets.updateAsset(asset.id, {
                'remarks': noteController.text.trim(),
              });
              if (ctx.mounted) Navigator.pop(ctx, ok);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    // null = cancelled/dismissed; false = save failed; true = saved.
    if (saved == false && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Note not saved: ${assets.error ?? 'Unknown error'}')),
      );
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF414752)),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: const Color(0xFF414752)),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
