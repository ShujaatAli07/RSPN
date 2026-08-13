// ============================================================================
// screens/assets/asset_detail_screen.dart
// ----------------------------------------------------------------------------
// Full field view of a single asset. Reads one row by id via a live stream.
// The "verified" toggle and status chip write back immediately.
// From here the user can Edit, Transfer Custody, or (admin) Delete.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app_routes.dart';
import '../../models/asset.dart';
import '../../providers/asset_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/form_print_service.dart';
import '../../widgets/common_widgets.dart';

class AssetDetailScreen extends StatelessWidget {
  final String assetId;

  const AssetDetailScreen({super.key, required this.assetId});

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetProvider>();
    final auth = context.watch<AuthProvider>();

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyP, control: true): () =>
            _printForm(context),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Asset Details'),
            actions: [
              IconButton(
                icon: const Icon(Icons.print_outlined),
                tooltip: 'Print Handing/Taking Form (Ctrl+P)',
                onPressed: () => _printForm(context),
              ),
              if (auth.canEdit)
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit',
                  onPressed: () async {
                    final asset = await assets.getAsset(assetId);
                    if (asset != null) {
                      if (context.mounted) {
                        AppNavigator.to(
                          context,
                          AppRoutes.assetForm,
                          arguments: asset,
                        );
                      }
                    }
                  },
                ),
            ],
          ),
      body: StreamBuilder<Asset>(
        stream: assets.streamAsset(assetId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final asset = snapshot.data!;
          return _buildContent(context, asset, assets, auth);
        },
      ),
        ),
      ),
    );
  }

  /// Fetches the current asset and opens the pre-print dialog.
  Future<void> _printForm(BuildContext context) async {
    final assets = context.read<AssetProvider>();
    final auth = context.read<AuthProvider>();
    final asset = await assets.getAsset(assetId);
    if (!context.mounted || asset == null) return;

    final data = await showDialog<HandingTakingFormData>(
      context: context,
      builder: (_) => _PrintFormDialog(asset: asset, auth: auth),
    );
    if (data == null || !context.mounted) return;

    await _sendToPrinter(context, asset, data);
  }

  Future<void> _sendToPrinter(
    BuildContext context,
    Asset asset,
    HandingTakingFormData data,
  ) async {
    try {
      await FormPrintService.printForm(asset: asset, data: data);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Print failed: $e')),
        );
      }
    }
  }

  Widget _buildContent(
    BuildContext context,
    Asset asset,
    AssetProvider assets,
    AuthProvider auth,
  ) {
    final fmt = NumberFormat.currency(locale: 'en_PK', symbol: 'Rs ');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  asset.itemName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '${asset.category} · ${asset.typeOfItem}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF414752),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    StatusChip(status: asset.status, verified: asset.verified),
                    const Spacer(),
                    // Verified toggle — writes back immediately (admin only).
                    Switch(
                      value: asset.verified,
                      onChanged: auth.isAdmin
                          ? (v) => assets.markVerified(asset.id, verified: v)
                          : null,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Verified',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Identification
        _SectionCard(
          icon: Icons.qr_code_2,
          title: 'Identification',
          children: [
            DetailField(label: 'Inventory Code', value: asset.inventoryCode),
            DetailField(label: 'Serial No', value: asset.serialNo),
            DetailField(label: 'Item Type', value: asset.typeOfItem),
          ],
        ),
        const SizedBox(height: 12),

        // Assignment
        _SectionCard(
          icon: Icons.assignment_ind,
          title: 'Assignment',
          children: [
            DetailField(label: 'Project', value: asset.project),
            DetailField(label: 'Custody', value: asset.custody),
            DetailField(label: 'Location', value: asset.location),
          ],
        ),
        const SizedBox(height: 12),

        // Financial
        _SectionCard(
          icon: Icons.payments,
          title: 'Financial Details',
          children: [
            DetailField(
              label: 'Year of Purchase',
              value: asset.yearOfPurchase == null
                  ? '—'
                  : DateFormat('yyyy').format(asset.yearOfPurchase!),
            ),
            if (asset.marketValue != null)
              DetailField(
                label: 'Est. Market Value',
                value: fmt.format(asset.marketValue!),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Depreciation (optional)
        if (asset.depreciationEnabled) ...[
          _SectionCard(
            icon: Icons.trending_down,
            title: 'Depreciation',
            children: [
              DetailField(
                label: 'Purchased Value',
                value: fmt.format(asset.purchaseValue),
              ),
              DetailField(
                label: 'Depreciation Start',
                value: asset.depreciationStartDate == null
                    ? asset.yearOfPurchase == null
                        ? '—'
                        : DateFormat('MMM d, yyyy')
                              .format(asset.yearOfPurchase!)
                    : DateFormat('MMM d, yyyy')
                          .format(asset.depreciationStartDate!),
              ),
              DetailField(
                label: 'Useful Life',
                value: '${asset.usefulLifeYears} years',
              ),
              DetailField(
                label: 'Salvage Value',
                value: fmt.format(asset.salvageValue),
              ),
              DetailField(
                label: 'Annual Depreciation',
                value: fmt.format(asset.annualDepreciation),
              ),
              DetailField(
                label: 'Current Book Value',
                value: fmt.format(asset.depreciatedValue()),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],

        // Audit status
        _SectionCard(
          icon: Icons.fact_check,
          title: 'Audit Status',
          children: [
            DetailField(
              label: 'Last Verified',
              value: asset.lastVerifiedAt == null
                  ? 'Never'
                  : DateFormat('MMM d, yyyy').format(asset.lastVerifiedAt!),
            ),
            DetailField(label: 'Status', value: asset.status),
            if (asset.remarks.isNotEmpty)
              DetailField(label: 'Remarks', value: asset.remarks),
          ],
        ),
        const SizedBox(height: 12),

        // Actions
        if (auth.canEdit) ...[
          OutlinedButton.icon(
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Transfer Custody'),
            onPressed: () => AppNavigator.to(
              context,
              AppRoutes.custodyTransfer,
              arguments: asset,
            ),
          ),
          const SizedBox(height: 8),
          if (auth.isAdmin)
            OutlinedButton.icon(
              icon: const Icon(Icons.delete_outline, color: Color(0xFFBA1A1A)),
              label: const Text(
                'Delete Asset',
                style: TextStyle(color: Color(0xFFBA1A1A)),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFBA1A1A)),
              ),
              onPressed: () => _confirmDelete(context, assets, asset),
            ),
        ],
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AssetProvider assets,
    Asset asset,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Asset?'),
        content: Text(
          'Are you sure you want to delete "${asset.itemName}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final success = await assets.deleteAsset(asset.id);
      if (success && context.mounted) {
        Navigator.pop(context);
      }
    }
  }
}

/// Pre-print dialog: lets the user review/correct the form fields (names,
/// titles, quantity, condition and date) before the form is sent to print.
class _PrintFormDialog extends StatefulWidget {
  final Asset asset;
  final AuthProvider auth;

  const _PrintFormDialog({required this.asset, required this.auth});

  @override
  State<_PrintFormDialog> createState() => _PrintFormDialogState();
}

class _PrintFormDialogState extends State<_PrintFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _handedOverByName;
  late final TextEditingController _handedOverByTitle;
  late final TextEditingController _receivedByName;
  late final TextEditingController _receivedByTitle;
  late final TextEditingController _quantity;
  late final TextEditingController _condition;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    _handedOverByName = TextEditingController(
      text: widget.auth.profile?.name ?? '',
    );
    _handedOverByTitle = TextEditingController();
    _receivedByName = TextEditingController(text: widget.asset.custody);
    _receivedByTitle = TextEditingController();
    _quantity = TextEditingController(text: '1');
    _condition = TextEditingController();
    _date = DateTime.now();
  }

  @override
  void dispose() {
    _handedOverByName.dispose();
    _handedOverByTitle.dispose();
    _receivedByName.dispose();
    _receivedByTitle.dispose();
    _quantity.dispose();
    _condition.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      HandingTakingFormData(
        handedOverByName: _handedOverByName.text.trim(),
        handedOverByTitle: _handedOverByTitle.text.trim(),
        receivedByName: _receivedByName.text.trim(),
        receivedByTitle: _receivedByTitle.text.trim(),
        date: _date,
        quantity: _quantity.text.trim().isEmpty
            ? '1'
            : _quantity.text.trim(),
        condition: _condition.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Print Handing / Taking Form'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.asset.itemName}\n${widget.asset.inventoryCode}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF414752),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Handed Over By',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _handedOverByName,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _handedOverByTitle,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 16),
              Text(
                'Received By',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _receivedByName,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _receivedByTitle,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantity,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quantity'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _condition,
                      decoration: const InputDecoration(
                        labelText: 'Condition (New/Used)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                  );
                  if (picked != null) setState(() => _date = picked);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Date'),
                  child: Text(DateFormat('MMM d, yyyy').format(_date)),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.print_outlined),
          label: const Text('Print'),
        ),
      ],
    );
  }
}

/// A titled card containing a grid of [DetailField]s.
class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(icon: icon, title: title),
            const SizedBox(height: 12),
            Wrap(
              spacing: 24,
              runSpacing: 16,
              children: [
                for (final c in children) SizedBox(width: 200, child: c),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
