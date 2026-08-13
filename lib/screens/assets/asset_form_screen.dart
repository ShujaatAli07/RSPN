// ============================================================================
// screens/assets/asset_form_screen.dart
// ----------------------------------------------------------------------------
// Add/Edit Asset form. On save it writes to the `assets` collection. Required
// fields are validated client-side before writing. When editing an existing
// asset, a pre-populated [Asset] is passed in via the route arguments.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../constants.dart';
import '../../models/asset.dart';
import '../../providers/asset_provider.dart';
import '../../widgets/common_widgets.dart';

class AssetFormScreen extends StatefulWidget {
  final Asset? asset; // null = create new

  const AssetFormScreen({super.key, this.asset});

  @override
  State<AssetFormScreen> createState() => _AssetFormScreenState();
}

class _AssetFormScreenState extends State<AssetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _category;
  late final TextEditingController _typeOfItem;
  late final TextEditingController _itemName;
  late final TextEditingController _inventoryCode;
  late final TextEditingController _serialNo;
  late final TextEditingController _project;
  late final TextEditingController _custody;
  late final TextEditingController _location;
  late final TextEditingController _purchaseValue;
  late final TextEditingController _marketValue;
  late final TextEditingController _remarks;
  late final TextEditingController _usefulLifeYears;
  late final TextEditingController _salvageValue;
  DateTime? _yearOfPurchase;
  bool _flaggedForInsurance = false;
  bool _verified = false;
  String _status = AssetStatus.active;
  bool _depreciationEnabled = false;
  DateTime? _depreciationStartDate;

  bool get _isEdit => widget.asset != null;

  @override
  void initState() {
    super.initState();
    final a = widget.asset;
    _category = TextEditingController(text: a?.category ?? '');
    _typeOfItem = TextEditingController(text: a?.typeOfItem ?? '');
    _itemName = TextEditingController(text: a?.itemName ?? '');
    _inventoryCode = TextEditingController(text: a?.inventoryCode ?? '');
    _serialNo = TextEditingController(text: a?.serialNo ?? '');
    _project = TextEditingController(text: a?.project ?? '');
    _custody = TextEditingController(text: a?.custody ?? 'PO/IT');
    _location = TextEditingController(text: a?.location ?? 'IT Store');
    _purchaseValue = TextEditingController(
      text: a?.purchaseValue.toString() ?? '',
    );
    _marketValue = TextEditingController(
      text: a?.marketValue?.toString() ?? '',
    );
    _remarks = TextEditingController(text: a?.remarks ?? '');
    _yearOfPurchase = a?.yearOfPurchase;
    _flaggedForInsurance = a?.flaggedForInsurance ?? false;
    _verified = a?.verified ?? false;
    _status = a?.status ?? AssetStatus.active;
    _depreciationEnabled = a?.depreciationEnabled ?? false;
    _depreciationStartDate = a?.depreciationStartDate;
    _usefulLifeYears = TextEditingController(
      text: a != null && a.usefulLifeYears > 0
          ? a.usefulLifeYears.toString()
          : '',
    );
    _salvageValue = TextEditingController(
      text: a != null && a.salvageValue > 0 ? a.salvageValue.toString() : '',
    );
  }

  @override
  void dispose() {
    _category.dispose();
    _typeOfItem.dispose();
    _itemName.dispose();
    _inventoryCode.dispose();
    _serialNo.dispose();
    _project.dispose();
    _custody.dispose();
    _location.dispose();
    _purchaseValue.dispose();
    _marketValue.dispose();
    _remarks.dispose();
    _usefulLifeYears.dispose();
    _salvageValue.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final data = <String, dynamic>{
      'category': _category.text.trim(),
      'typeOfItem': _typeOfItem.text.trim(),
      'itemName': _itemName.text.trim(),
      'inventoryCode': _inventoryCode.text.trim(),
      'serialNo': _serialNo.text.trim(),
      'project': _project.text.trim(),
      'custody': _custody.text.trim(),
      'location': _location.text.trim(),
      'flaggedForInsurance': _flaggedForInsurance,
      'verified': _verified,
      'status': _status,
      'remarks': _remarks.text.trim(),
    };

    // yearOfPurchase — stored as a date-only string (handled in the backend
    // service). Date-only avoids timezone shifts when the server converts to
    // MySQL's DATE column.
    if (_yearOfPurchase != null) {
      data['yearOfPurchase'] = _dateOnly(_yearOfPurchase!);
    }

    // marketValue: only send it when flagged for insurance. When the flag is
    // turned off we intentionally leave any existing value untouched so a
    // previously recorded valuation is not destroyed.
    if (_flaggedForInsurance) {
      data['marketValue'] = double.tryParse(_marketValue.text) ?? 0;
    }

    // Optional depreciation. Purchase value is the depreciable base. When
    // depreciation is disabled we only clear the `depreciationEnabled` flag —
    // previously stored financial values are preserved (the UI hides them,
    // and the calculation simply stops).
    data['depreciationEnabled'] = _depreciationEnabled;
    if (_depreciationEnabled) {
      data['purchaseValue'] = double.tryParse(_purchaseValue.text) ?? 0;
      data['depreciationStartDate'] =
          _depreciationStartDate == null
              ? null
              : _dateOnly(_depreciationStartDate!);
      data['usefulLifeYears'] = double.tryParse(_usefulLifeYears.text) ?? 0;
      data['salvageValue'] = double.tryParse(_salvageValue.text) ?? 0;
    }

    final assets = context.read<AssetProvider>();
    final bool success;
    if (_isEdit) {
      success = await assets.updateAsset(widget.asset!.id, data);
    } else {
      success = await assets.createAsset(data);
    }

    if (success && mounted) {
      Navigator.pop(context);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Save failed: ${assets.error ?? 'Unknown error'}'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Asset' : 'Add New Asset')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sectionTitle(Icons.category, 'Asset Type'),
              EditableDropdownField(
                field: OptionFields.category,
                label: 'Category',
                initialValue: _category.text.isEmpty ? null : _category.text,
                onChanged: (v) => setState(() => _category.text = v ?? ''),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Select a category' : null,
              ),
              const SizedBox(height: 12),
              EditableDropdownField(
                field: OptionFields.typeOfItem,
                label: 'Type of Item',
                initialValue: _typeOfItem.text.isEmpty ? null : _typeOfItem.text,
                onChanged: (v) => setState(() => _typeOfItem.text = v ?? ''),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _itemName,
                decoration: const InputDecoration(labelText: 'Item Name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 24),

              _sectionTitle(Icons.qr_code_2, 'Identifiers'),
              TextFormField(
                controller: _inventoryCode,
                decoration: const InputDecoration(labelText: 'Inventory Code'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _serialNo,
                decoration: const InputDecoration(labelText: 'Serial No'),
              ),
              const SizedBox(height: 24),

              _sectionTitle(Icons.assignment_ind, 'Assignment'),
              EditableDropdownField(
                field: OptionFields.project,
                label: 'Project',
                initialValue: _project.text.isEmpty ? null : _project.text,
                onChanged: (v) => setState(() => _project.text = v ?? ''),
              ),
              const SizedBox(height: 12),
              EditableDropdownField(
                field: OptionFields.custody,
                label: 'Custody (Staff / Partner)',
                initialValue: _custody.text.isEmpty ? null : _custody.text,
                onChanged: (v) => setState(() => _custody.text = v ?? ''),
              ),
              const SizedBox(height: 12),
              EditableDropdownField(
                field: OptionFields.location,
                label: 'Physical Location',
                initialValue: _location.text.isEmpty ? null : _location.text,
                onChanged: (v) => setState(() => _location.text = v ?? ''),
              ),
              const SizedBox(height: 24),

              _sectionTitle(Icons.payments, 'Financials'),
              // Year of purchase picker
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _yearOfPurchase ?? DateTime(2020),
                    firstDate: DateTime(1990),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => _yearOfPurchase = picked);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Year of Purchase',
                  ),
                  child: Text(
                    _yearOfPurchase == null
                        ? 'Select date (optional)'
                        : '${_yearOfPurchase!.year}',
                  ),
                ),
              ),
              const SizedBox(height: 24),

              _sectionTitle(Icons.trending_down, 'Depreciation'),
              SwitchListTile(
                title: const Text('Track Depreciation'),
                subtitle: const Text(
                  'Optional. Computes the book value using the straight-line '
                  'method.',
                ),
                value: _depreciationEnabled,
                onChanged: (v) => setState(() => _depreciationEnabled = v),
              ),
              if (_depreciationEnabled) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _purchaseValue,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Purchased Value (Rs)',
                  ),
                  validator: (v) {
                    final val = double.tryParse(v ?? '');
                    if (val == null || val <= 0) {
                      return 'Enter the purchase value';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          _depreciationStartDate ?? _yearOfPurchase ?? DateTime(2020),
                      firstDate: DateTime(1990),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setState(() => _depreciationStartDate = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Depreciation Start Date',
                    ),
                    child: Text(
                      _depreciationStartDate == null
                          ? 'Select date (optional, defaults to Year of Purchase)'
                          : DateFormat('MMM d, yyyy')
                                .format(_depreciationStartDate!),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _usefulLifeYears,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Useful Life (years)',
                  ),
                  validator: (v) {
                    final val = double.tryParse(v ?? '');
                    if (val == null || val <= 0) {
                      return 'Enter a useful life in years';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _salvageValue,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Salvage Value (Rs)',
                  ),
                  validator: (v) {
                    if ((v ?? '').isNotEmpty &&
                        (double.tryParse(v!) ?? 0) < 0) {
                      return 'Cannot be negative';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 24),

              _sectionTitle(Icons.fact_check, 'Status & Remarks'),
              SwitchListTile(
                title: const Text('Physically Verified'),
                subtitle: const Text('Asset exists and matches record'),
                value: _verified,
                onChanged: (v) => setState(() => _verified = v),
              ),
              SwitchListTile(
                title: const Text('Flag for Insurance'),
                subtitle: const Text('High-value item requiring coverage'),
                value: _flaggedForInsurance,
                onChanged: (v) => setState(() => _flaggedForInsurance = v),
              ),
              if (_flaggedForInsurance) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _marketValue,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Market Value (Rs)',
                  ),
                  validator: (v) {
                    if ((v ?? '').isNotEmpty &&
                        (double.tryParse(v!) ?? -1) < 0) {
                      return 'Enter a valid amount';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 12),
              EditableDropdownField(
                field: OptionFields.status,
                label: 'Status',
                initialValue: _status,
                onChanged: (v) =>
                    setState(() => _status = v ?? AssetStatus.active),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _remarks,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Remarks'),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _save,
                      child: const Text('Save Asset'),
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

  /// Formats a local [DateTime] as a `yyyy-MM-dd` string without any timezone
  /// shift so the backend can store it verbatim in a DATE column.
  String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF005dac)),
        const SizedBox(width: 8),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}
