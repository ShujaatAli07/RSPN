// ============================================================================
// screens/custody/custody_transfer_screen.dart
// ----------------------------------------------------------------------------
// Custody Transfer: reassign an asset's custody/location. On confirm, it
// updates the asset's `custody`/`location` fields AND appends a new row to
// the `custody_history` table in a single backend transaction (atomic).
// It also shows the recent transfer history as a timeline.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../constants.dart';
import '../../models/asset.dart';
import '../../models/custody_history.dart';
import '../../providers/asset_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';

class CustodyTransferScreen extends StatefulWidget {
  final Asset asset;

  const CustodyTransferScreen({super.key, required this.asset});

  @override
  State<CustodyTransferScreen> createState() => _CustodyTransferScreenState();
}

class _CustodyTransferScreenState extends State<CustodyTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _toCustody;
  late final TextEditingController _toLocation;
  late final TextEditingController _note;
  DateTime _transferDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _toCustody = TextEditingController();
    _toLocation = TextEditingController();
    _note = TextEditingController();
  }

  @override
  void dispose() {
    _toCustody.dispose();
    _toLocation.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _confirmTransfer() async {
    if (!_formKey.currentState!.validate()) return;
    final assets = context.read<AssetProvider>();
    final auth = context.read<AuthProvider>();

    final success = await assets.transferCustody(
      assetId: widget.asset.id,
      fromCustody: widget.asset.custody,
      toCustody: _toCustody.text.trim(),
      fromLocation: widget.asset.location,
      toLocation: _toLocation.text.trim(),
      recordedBy: auth.profile?.name ?? 'unknown',
      note: _note.text.trim(),
      transferDate: _transferDate,
    );

    if (success && mounted) {
      Navigator.pop(context);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Transfer failed: ${assets.error ?? 'Unknown error'}'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Transfer Custody')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Summary card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFecedf6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.laptop_mac,
                      color: Color(0xFF005dac),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.asset.itemName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          widget.asset.inventoryCode,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: Color(0xFF414752),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Current Holder: ${widget.asset.custody}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Form
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EditableDropdownField(
                  field: OptionFields.custody,
                  optionsStream: assets.streamCustodyOptions(),
                  label: 'New Custody (Name or ID)',
                  onChanged: (v) => _toCustody.text = v ?? '',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _toLocation,
                  decoration: const InputDecoration(
                    labelText: 'Target Location',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                // Transfer date (editable)
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _transferDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 30)),
                    );
                    if (picked != null) setState(() => _transferDate = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Transfer Date',
                    ),
                    child: Text(
                      DateFormat('MMM d, yyyy').format(_transferDate),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _note,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Transfer Reason / Notes (Optional)',
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _confirmTransfer,
                  icon: const Icon(Icons.check),
                  label: const Text('Confirm Transfer'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // History timeline
          const Text(
            'Recent Movements',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          StreamBuilder<List<CustodyHistory>>(
            stream: assets.streamCustodyHistory(widget.asset.id),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final history = snapshot.data!;
              if (history.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No transfer history yet.'),
                );
              }
              return Column(
                children: [
                  for (final h in history)
                    ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.circle,
                        size: 12,
                        color: Color(0xFF005dac),
                      ),
                      title: Text(
                        '${h.fromCustody} → ${h.toCustody}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      subtitle: Text(
                        '${DateFormat('MMM d, yyyy').format(h.transferDate)} · ${h.recordedBy}\n${h.note.isEmpty ? '' : h.note}',
                      ),
                      isThreeLine: true,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
