// ============================================================================
// widgets/common_widgets.dart
// ----------------------------------------------------------------------------
// Reusable UI widgets shared across screens (status chips, asset cards,
// section headers, empty/loading states). Keeps the individual screens
// focused on their own logic instead of duplicating layout code.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants.dart';
import '../models/asset.dart';
import '../providers/asset_provider.dart';

/// A tonal status chip. Color maps to the asset's lifecycle status.
class StatusChip extends StatelessWidget {
  final String status;
  final bool? verified; // optional override for verified/unverified chips

  const StatusChip({super.key, required this.status, this.verified});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = _colors();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon(), size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  (Color, Color, String) _colors() {
    if (verified != null) {
      return verified!
          ? (const Color(0x1A00685C), const Color(0xFF00685C), 'Verified')
          : (const Color(0x1A404040), const Color(0xFFBA1A1A), 'Not Verified');
    }
    switch (status) {
      case AssetStatus.active:
        return (const Color(0x1A1976D2), const Color(0xFF1976D2), 'Active');
      case AssetStatus.lost:
        return (const Color(0x1ABA1A1A), const Color(0xFFBA1A1A), 'Lost');
      case AssetStatus.auctioned:
        return (const Color(0x1A00685C), const Color(0xFF00685C), 'Auctioned');
      case AssetStatus.removedFromAuction:
        return (const Color(0x1A717783), const Color(0xFF717783), 'Removed');
      case AssetStatus.pendingAuction:
        return (const Color(0x1AB45309), const Color(0xFFB45309), 'Pending');
      default:
        return (const Color(0x1A717783), const Color(0xFF717783), status);
    }
  }

  IconData _icon() {
    switch (status) {
      case AssetStatus.lost:
        return Icons.help_outline;
      case AssetStatus.auctioned:
        return Icons.gavel;
      case AssetStatus.pendingAuction:
        return Icons.pending_actions;
      default:
        return Icons.check_circle_outline;
    }
  }
}

/// A compact card summarizing an asset (used in lists and grids).
class AssetCard extends StatelessWidget {
  final Asset asset;
  final VoidCallback? onTap;

  const AssetCard({super.key, required this.asset, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFecedf6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _categoryIcon(),
                      color: const Color(0xFF005dac),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          asset.itemName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${asset.category} · ${asset.typeOfItem}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: const Color(0xFF414752)),
                        ),
                      ],
                    ),
                  ),
                  StatusChip(status: asset.status, verified: asset.verified),
                ],
              ),
              const SizedBox(height: 12),
              _monoCode(asset.inventoryCode),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 16,
                    color: Color(0xFF414752),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      asset.custody,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const Text('•', style: TextStyle(color: Color(0xFFc1c6d4))),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: Color(0xFF414752),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      asset.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _categoryIcon() {
    switch (asset.category) {
      case 'Computer Equipment':
        return Icons.laptop_mac;
      case 'Office Equipment':
        return Icons.print;
      case 'Furniture':
        return Icons.chair;
      default:
        return Icons.inventory_2;
    }
  }

  Widget _monoCode(String code) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFf2f3fc),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFc1c6d4)),
      ),
      child: Text(
        code,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 10,
          color: Color(0xFF414752),
        ),
      ),
    );
  }
}

/// A professional one-row list tile summarizing an asset (used in list views).
class AssetListTile extends StatelessWidget {
  final Asset asset;
  final VoidCallback? onTap;

  const AssetListTile({super.key, required this.asset, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFecedf6),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(_categoryIcon(), color: const Color(0xFF005dac)),
        ),
        title: Text(
          asset.itemName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              '${asset.inventoryCode} · ${asset.category} · ${asset.typeOfItem}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF414752),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  size: 14,
                  color: Color(0xFF717783),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    asset.custody.isEmpty ? 'Unassigned' : asset.custody,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: Color(0xFF717783),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    asset.location.isEmpty ? 'Unknown' : asset.location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StatusChip(status: asset.status, verified: asset.verified),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: Color(0xFFc1c6d4)),
          ],
        ),
      ),
    );
  }

  IconData _categoryIcon() {
    switch (asset.category) {
      case 'Computer Equipment':
        return Icons.laptop_mac;
      case 'Office Equipment':
        return Icons.print;
      case 'Furniture':
        return Icons.chair;
      default:
        return Icons.inventory_2;
    }
  }
}

/// A section header with an icon (used in the detail/form screens).
class SectionHeader extends StatelessWidget {  final IconData icon;
  final String title;

  const SectionHeader({super.key, required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF005dac)),
        const SizedBox(width: 8),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

/// A labeled field pair (label + value) used in detail screens.
class DetailField extends StatelessWidget {
  final String label;
  final String value;

  const DetailField({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: const Color(0xFF414752)),
        ),
        const SizedBox(height: 2),
        Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    );
  }
}

/// Loading / empty / error states for stream-driven screens.
class StreamState extends StatelessWidget {
  final bool hasData;
  final Widget child;

  const StreamState({super.key, required this.hasData, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    return child;
  }
}

/// A dropdown that loads its options from the backend (the `asset_options`
/// table) and lets the user add new values or delete existing ones.
class EditableDropdownField extends StatefulWidget {
  final String field; // OptionFields key, e.g. OptionFields.category
  final String label;
  final String? initialValue;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;

  /// Optional override for the option source. When null the widget uses
  /// `streamOptions(field)`; pass e.g. `streamCustodyOptions()` to show all
  /// custody holders present in the data, not just the editable list.
  final Stream<List<String>>? optionsStream;

  const EditableDropdownField({
    super.key,
    required this.field,
    required this.label,
    required this.onChanged,
    this.initialValue,
    this.validator,
    this.optionsStream,
  });

  @override
  State<EditableDropdownField> createState() => _EditableDropdownFieldState();
}

class _EditableDropdownFieldState extends State<EditableDropdownField> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  late Stream<List<String>> _optionsStream;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue ?? '');
    _optionsStream = widget.optionsStream ??
        context.read<AssetProvider>().streamOptions(widget.field);
  }

  @override
  void didUpdateWidget(covariant EditableDropdownField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.field != oldWidget.field ||
        widget.optionsStream != oldWidget.optionsStream) {
      _optionsStream = widget.optionsStream ??
          context.read<AssetProvider>().streamOptions(widget.field);
    }
    // Sync when the parent changes the value externally (e.g. an option was
    // added via the + button). Skip while the user is typing so we don't
    // clobber their input.
    if (oldWidget.initialValue != widget.initialValue &&
        !_focusNode.hasFocus &&
        _controller.text != (widget.initialValue ?? '')) {
      _controller.text = widget.initialValue ?? '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetProvider>();

    return StreamBuilder<List<String>>(
      stream: _optionsStream,
      builder: (context, snapshot) {
        final options = snapshot.data ?? const <String>[];
        // Always keep the current value visible even if it was deleted.
        final current = widget.initialValue;
        final items = <String>[...options];
        if (current != null && current.isNotEmpty && !items.contains(current)) {
          items.add(current);
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: RawAutocomplete<String>(
                textEditingController: _controller,
                focusNode: _focusNode,
                displayStringForOption: (o) => o,
                optionsBuilder: (value) {
                  final query = value.text.trim().toLowerCase();
                  if (query.isEmpty) return items;
                  return items
                      .where((o) => o.toLowerCase().contains(query))
                      .toList();
                },
                onSelected: (selection) => widget.onChanged(selection),
                fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
                  return TextFormField(
                    controller: controller,
                    focusNode: focusNode,
                    decoration: InputDecoration(labelText: widget.label),
                    validator: widget.validator,
                    onChanged: (text) => widget.onChanged(text),
                    onEditingComplete: onSubmitted,
                  );
                },
                optionsViewBuilder: (context, onSelected, options) {
                  return Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(4),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: options.length,
                        itemBuilder: (context, i) {
                          final o = options.elementAt(i);
                          return ListTile(
                            dense: true,
                            title: Text(o),
                            onTap: () => onSelected(o),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Add ${widget.label}',
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => _addValue(assets),
            ),
            IconButton(
              tooltip: 'Manage ${widget.label}',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _manageValues(assets, items),
            ),
          ],
        );
      },
    );
  }

  /// Prompts for a new value and saves it to the backend, then selects it.
  Future<void> _addValue(AssetProvider assets) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Add ${widget.label}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'New value'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (value == null || value.isEmpty) return;

    final ok = await assets.addOption(widget.field, value);
    if (ok && mounted) {
      _controller.text = value;
      widget.onChanged(value);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added "$value" to ${widget.label}')),
      );
    }
  }

  /// Shows a dialog to delete an existing option value.
  Future<void> _manageValues(
    AssetProvider assets,
    List<String> options,
  ) async {
    final list = [...options];
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          return AlertDialog(
            title: Text('Manage ${widget.label}'),
            content: SizedBox(
              width: double.maxFinite,
              child: list.isEmpty
                  ? const Text('No options available.')
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: list.length,
                      itemBuilder: (context, i) {
                        final o = list[i];
                        return ListTile(
                          dense: true,
                          title: Text(o),
                          trailing: IconButton(
                            tooltip: 'Delete $o',
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Color(0xFFBA1A1A),
                            ),
                            onPressed: () async {
                              final ok = await assets.deleteOption(
                                widget.field,
                                o,
                              );
                              if (ok && mounted) {
                                setDialogState(() => list.remove(o));
                                // If the deleted value was selected in the
                                // form, clear it so it is not re-added to the
                                // dropdown's item list.
                                if (o == widget.initialValue) {
                                  _controller.clear();
                                  widget.onChanged(null);
                                }
                              }
                            },
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Empty-list placeholder.
class EmptyState extends StatelessWidget {
  final String message;
  final IconData icon;

  const EmptyState({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: const Color(0xFFc1c6d4)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
