// ============================================================================
// screens/insurance/insurance_screen.dart
// ----------------------------------------------------------------------------
// Insurance: assets flagged with marketValue for insurance. Sums `marketValue`
// client-side for the total insured value. Shows a premium summary card and
// the list of high-value assets.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/asset.dart';
import '../../providers/asset_provider.dart';
import '../../widgets/common_widgets.dart';

class InsuranceScreen extends StatelessWidget {
  const InsuranceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetProvider>();
    final fmt = NumberFormat.currency(locale: 'en_PK', symbol: 'Rs ');

    return Scaffold(
      appBar: AppBar(title: const Text('Insurance Valuations')),
      body: StreamBuilder<List<Asset>>(
        stream: assets.streamInsuranceAssets(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snapshot.data!;
          final total = list.fold<double>(
            0,
            (sum, a) => sum + (a.marketValue ?? 0),
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Premium summary card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF005dac), Color(0xFF1976D2)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL INSURED VALUE',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: const Color(0xFFD4E3FF),
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      fmt.format(total),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${list.length} Assets Covered',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'High-Value Assets',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (list.isEmpty)
                const EmptyState(message: 'No assets flagged for insurance')
              else
                for (final asset in list)
                  _InsuranceCard(asset: asset, fmt: fmt),
            ],
          );
        },
      ),
    );
  }
}

class _InsuranceCard extends StatelessWidget {
  final Asset asset;
  final NumberFormat fmt;

  const _InsuranceCard({required this.asset, required this.fmt});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFe6e8f0),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shield_outlined,
                color: Color(0xFF005dac),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fmt.format(asset.marketValue ?? 0),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    asset.itemName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${asset.inventoryCode} · ${asset.location}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF414752),
                    ),
                  ),
                ],
              ),
            ),
            StatusChip(status: 'active', verified: asset.verified),
          ],
        ),
      ),
    );
  }
}
