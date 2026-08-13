// ============================================================================
// screens/verification/verification_screen.dart
// ----------------------------------------------------------------------------
// Verification/Audit: bulk-friendly physical stock-take screen. Shows a
// progress ring, a Pending/Verified segmented filter, and a list of assets
// with checkboxes. Tapping "Mark Verified" updates `verified: true` and
// `lastVerifiedAt` (server time) immediately.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/asset.dart';
import '../../providers/asset_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  int _tab = 0; // 0 = pending, 1 = verified
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Verification / Audit')),
      body: StreamBuilder<List<Asset>>(
        stream: assets.streamAssets(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.data!;
          final pending = all.where((a) => !a.verified).toList();
          final verified = all.where((a) => a.verified).toList();
          final shown = _filter(_tab == 0 ? pending : verified);

          return Column(
            children: [
              _buildSearchBar(),
              _buildProgress(all.length, verified.length),
              _buildSegmentedFilter(),
              Expanded(
                child: shown.isEmpty
                    ? const EmptyState(message: 'No assets in this view')
                    : ListView.builder(
                        itemCount: shown.length,
                        itemBuilder: (context, i) {
                          final asset = shown[i];
                          return _VerificationTile(
                            asset: asset,
                            enabled: auth.isAdmin,
                            onToggle: (v) =>
                                _toggleVerified(assets, asset, v),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _toggleVerified(
    AssetProvider assets,
    Asset asset,
    bool value,
  ) async {
    final ok = await assets.markVerified(asset.id, verified: value);
    if (ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Update failed: ${assets.error ?? 'Unknown error'}')),
    );
  }

  /// Applies the free-text search across name, code, serial and custody.
  List<Asset> _filter(List<Asset> assets) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return assets;
    return assets.where((a) {
      return a.itemName.toLowerCase().contains(q) ||
          a.inventoryCode.toLowerCase().contains(q) ||
          a.serialNo.toLowerCase().contains(q) ||
          a.custody.toLowerCase().contains(q);
    }).toList();
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _query = v),
        decoration: InputDecoration(
          hintText: 'Search by Name, Code, Serial, Custody',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildProgress(int total, int verified) {
    final pct = total == 0 ? 0.0 : verified / total;
    return Container(
      padding: const EdgeInsets.all(16),
      color: const Color(0xFFf9f9ff),
      child: Column(
        children: [
          // Progress ring
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: pct,
                  strokeWidth: 10,
                  backgroundColor: const Color(0xFFe0e2ea),
                  color: const Color(0xFF005dac),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$verified',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(
                        'Verified',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$total total assets in current audit pool',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedFilter() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 0, label: Text('Pending')),
          ButtonSegment(value: 1, label: Text('Verified')),
        ],
        selected: {_tab},
        onSelectionChanged: (s) => setState(() => _tab = s.first),
      ),
    );
  }
}

/// A single row in the verification list with a checkbox.
class _VerificationTile extends StatelessWidget {
  final Asset asset;
  final bool enabled;
  final ValueChanged<bool> onToggle;

  const _VerificationTile({
    required this.asset,
    required this.enabled,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      secondary: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFFecedf6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.laptop_mac, color: Color(0xFF414752)),
      ),
      title: Text(asset.itemName),
      subtitle: Text(
        '${asset.inventoryCode} · ${asset.custody}',
        style: const TextStyle(fontSize: 12),
      ),
      value: asset.verified,
      onChanged: enabled ? (v) => onToggle(v ?? false) : null,
    );
  }
}
