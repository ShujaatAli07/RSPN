// ============================================================================
// screens/assets/asset_import_screen.dart
// ----------------------------------------------------------------------------
// Admin-only bulk import from an Excel file (.xlsx/.xls). Every sheet whose
// first row is a header row is scanned; headers are matched to asset fields
// using a tolerant alias map (e.g. "Item Name", "Name", "Asset" all map to
// `itemName`). Sheets that carry the required "Item Name" and "Inventory Code"
// columns are treated as data sheets and their rows are combined, so multi-sheet
// workbooks import fully instead of only the first sheet. Recognised rows are
// previewed, then written to the backend in one bulk request. Rows without a
// value for itemName/inventoryCode are skipped and reported.
// ============================================================================

import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../utils/xlsx_sanitizer.dart';

import '../../constants.dart';
import '../../providers/asset_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';

class AssetImportScreen extends StatefulWidget {
  const AssetImportScreen({super.key});

  @override
  State<AssetImportScreen> createState() => _AssetImportScreenState();
}

class _AssetImportScreenState extends State<AssetImportScreen> {
  PlatformFile? _file;
  bool _parsing = false;
  String? _parseError;

  List<Map<String, dynamic>> _ready = [];
  int _totalRows = 0;
  int _skippedRows = 0;
  List<String> _unknownColumns = [];
  List<String> _matchedFields = [];
  List<String> _sheetsWithData = [];

  bool _importing = false;
  int? _imported;

  @override
  Widget build(BuildContext context) {
    // Admin-only guard: the menu entry hides this screen, but the route
    // itself must also reject non-admins (e.g. via a deep link).
    if (!context.watch<AuthProvider>().isAdmin) {
      return const Scaffold(
        body: Center(
          child: EmptyState(
            message: 'Only admins can import assets.',
            icon: Icons.lock_outline,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Import from Excel')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _filePickerCard(),
            if (_parsing) const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            if (_parseError != null) ...[
              const SizedBox(height: 16),
              Card(
                color: const Color(0x1ABA1A1A),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _parseError!,
                    style: const TextStyle(color: Color(0xFFBA1A1A)),
                  ),
                ),
              ),
            ],
            if (_ready.isNotEmpty && !_parsing) ...[
              const SizedBox(height: 16),
              _summaryCard(),
              const SizedBox(height: 12),
              if (_unknownColumns.isNotEmpty) _unknownColumnsCard(),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _importing ? null : _import,
                icon: _importing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_upload_outlined),
                label: Text(
                  _importing
                      ? 'Importing…'
                      : 'Import ${_ready.length} asset${_ready.length == 1 ? '' : 's'}',
                ),
              ),
            ],
            if (_imported != null) ...[
              const SizedBox(height: 12),
              Card(
                color: const Color(0x1A00685C),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Imported $_imported asset${_imported == 1 ? '' : 's'} successfully.',
                    style: const TextStyle(
                      color: Color(0xFF00685C),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _filePickerCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1. Choose your Excel file',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Supported: .xlsx / .xls. The first row must be headers '
              '(e.g. "Item Name", "Inventory Code", "Category"). Rows without '
              'an item name or inventory code are skipped.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _parsing || _importing ? null : _pickFile,
              icon: const Icon(Icons.attach_file),
              label: Text(
                _file == null ? 'Choose file' : 'Selected: ${_file!.name}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('2. Review', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _summaryRow('Rows found', '$_totalRows'),
            _summaryRow('Ready to import', '${_ready.length}'),
            _summaryRow('Skipped (missing name/code)', '$_skippedRows'),
            _summaryRow(
              'Sheets with data',
              _sheetsWithData.isEmpty
                  ? '-'
                  : '${_sheetsWithData.length} (${_sheetsWithData.join(', ')})',
            ),
            const SizedBox(height: 8),
            const Text('Matched columns:',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final f in _matchedFields)
                  Chip(
                    label: Text(f),
                    visualDensity: VisualDensity.compact,
                    labelStyle: const TextStyle(fontSize: 11),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _unknownColumnsCard() {
    return Card(
      color: const Color(0x1AB45309),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ignored columns (not mapped to any field):',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(_unknownColumns.join(', '), style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // File selection + parsing
  // --------------------------------------------------------------------------

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx', 'xls'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.bytes == null) {
      if (!mounted) return;
      setState(() => _parseError = 'Could not read file bytes.');
      return;
    }
    if (!mounted) return;
    setState(() {
      _file = file;
      _parseError = null;
      _ready = [];
      _totalRows = 0;
      _skippedRows = 0;
      _unknownColumns = [];
      _matchedFields = [];
      _sheetsWithData = [];
      _imported = null;
    });
    _parseFile(file.bytes!);
  }

  void _parseFile(Uint8List bytes) {
    setState(() => _parsing = true);
    try {
      Excel excel;
      try {
        excel = Excel.decodeBytes(bytes);
      } on Exception catch (e) {
        // Some Excel files reference custom number formats with ids below
        // 164, which the `excel` parser rejects. Sanitize the stylesheet
        // (rename those ids) and retry before giving up.
        if (!e.toString().contains('numFmt')) rethrow;
        excel = Excel.decodeBytes(sanitizeXlsx(bytes));
      }
      if (excel.tables.isEmpty) {
        throw Exception('The file does not contain any sheets.');
      }

      // Scan every sheet and combine rows from each one that carries the
      // required header columns. This handles multi-sheet workbooks where the
      // bulk data lives on a sheet other than the first one.
      final ready = <Map<String, dynamic>>[];
      final unknown = <String>[];
      final matchedAll = <String>{};
      final sheetsWithData = <String>[];
      var skipped = 0;

      for (final sheet in excel.tables.values) {
        final rows = sheet.rows;
        if (rows.isEmpty) continue;

        // Build the column -> asset-field map from this sheet's header row.
        final headers = rows.first.map(_cellToString).toList();
        final columnField = <int, String>{};
        final sheetUnknown = <String>[];
        for (var c = 0; c < headers.length; c++) {
          if (headers[c].isEmpty) continue;
          final field = _fieldForColumn(headers[c]);
          if (field == null) {
            sheetUnknown.add(headers[c]);
          } else {
            columnField[c] = field;
          }
        }

        final matched = columnField.values.toSet();
        if (!matched.contains('itemName') || !matched.contains('inventoryCode')) {
          // Not an asset-data sheet (e.g. instructions); ignore it.
          continue;
        }

        sheetsWithData.add(sheet.sheetName);
        unknown.addAll(sheetUnknown);
        matchedAll.addAll(matched);

        // Parse this sheet's data rows into asset documents.
        for (var r = 1; r < rows.length; r++) {
          final row = rows[r];
          if (row.isEmpty || row.every((cell) => _cellToString(cell).isEmpty)) {
            continue;
          }
          final doc = <String, dynamic>{};
          for (final entry in columnField.entries) {
            final cell = entry.key < row.length ? row[entry.key] : null;
            _applyField(doc, entry.value, cell);
          }
          final itemName = (doc['itemName'] as String? ?? '').trim();
          final inventoryCode = (doc['inventoryCode'] as String? ?? '').trim();
          if (itemName.isEmpty || inventoryCode.isEmpty) {
            skipped++;
            continue;
          }
          doc['itemName'] = itemName;
          doc['inventoryCode'] = inventoryCode;
          doc['category'] ??= 'Other';
          doc['typeOfItem'] ??= '';
          doc['status'] ??= AssetStatus.active;
          doc['verified'] ??= false;
          doc['flaggedForInsurance'] ??= false;
          doc['purchaseValue'] ??= 0;
          doc['farValue'] ??= 0;
          doc['remarks'] ??= '';
          ready.add(doc);
        }
      }

      if (sheetsWithData.isEmpty) {
        throw Exception(
          'No sheet found with the required columns '
          '"Item Name" and "Inventory Code".',
        );
      }

      if (!mounted) return;
      setState(() {
        _ready = ready;
        _totalRows = ready.length + skipped;
        _skippedRows = skipped;
        _unknownColumns = unknown;
        _matchedFields = matchedAll.toList();
        _sheetsWithData = sheetsWithData;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _parseError = e.toString();
        _ready = [];
      });
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  Future<void> _import() async {
    final assets = context.read<AssetProvider>();
    setState(() => _importing = true);
    final imported = await assets.importAssets(_ready);
    if (!mounted) return;
    setState(() {
      _importing = false;
      _imported = imported;
    });
    if (imported > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported $imported assets')),
      );
    } else if (assets.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: ${assets.error}')),
      );
    }
  }

  // --------------------------------------------------------------------------
  // Column header mapping
  // --------------------------------------------------------------------------

  static String _normHeader(String h) =>
      h.trim().toLowerCase().replaceAll(RegExp(r'[\s_\-/().]+'), '');

  static const Map<String, String> _columnToField = {
    'itemname': 'itemName', 'item': 'itemName', 'name': 'itemName',
    'assetname': 'itemName', 'itemdescription': 'itemName', 'asset': 'itemName',
    'inventorycode': 'inventoryCode', 'inventory': 'inventoryCode',
    'code': 'inventoryCode', 'inventoryno': 'inventoryCode',
    'invno': 'inventoryCode', 'assetcode': 'inventoryCode',
    'assetno': 'inventoryCode',
    'serialno': 'serialNo', 'serial': 'serialNo', 'serialnumber': 'serialNo',
    'category': 'category', 'assetcategory': 'category',
    'typeofitem': 'typeOfItem', 'itemtype': 'typeOfItem', 'type': 'typeOfItem',
    'project': 'project', 'projectname': 'project',
    'custody': 'custody', 'custodian': 'custody', 'heldby': 'custody',
    'responsible': 'custody', 'assignedto': 'custody',
    'custodystaffpartner': 'custody', 'staffpartner': 'custody',
    'location': 'location', 'sitelocation': 'location', 'office': 'location',
    'physicallocation': 'location', 'locationname': 'location',
    'yearofpurchase': 'yearOfPurchase', 'year': 'yearOfPurchase',
    'purchaseyear': 'yearOfPurchase', 'purchasedate': 'yearOfPurchase',
    'dateofpurchase': 'yearOfPurchase',
    'purchasevalue': 'purchaseValue', 'cost': 'purchaseValue',
    'purchasecost': 'purchaseValue', 'price': 'purchaseValue',
    'farvalue': 'farValue', 'far': 'farValue', 'faramount': 'farValue',
    'marketvalue': 'marketValue', 'market': 'marketValue',
    'currentvalue': 'marketValue', 'marketprice': 'marketValue',
    'flaggedforinsurance': 'flaggedForInsurance',
    'insurance': 'flaggedForInsurance', 'insuranceflag': 'flaggedForInsurance',
    'verified': 'verified', 'physicallyverified': 'verified',
    'isverified': 'verified',
    'status': 'status',
    'remarks': 'remarks', 'notes': 'remarks', 'comments': 'remarks',
  };

  static String? _fieldForColumn(String header) =>
      _columnToField[_normHeader(header)];

  // --------------------------------------------------------------------------
  // Cell parsing
  // --------------------------------------------------------------------------

  static String _cellToString(Data? cell) {
    final v = cell?.value;
    if (v == null) return '';
    return switch (v) {
      TextCellValue(:final value) => value.toString(),
      IntCellValue(:final value) => value.toString(),
      DoubleCellValue(:final value) => value.toString(),
      BoolCellValue(:final value) => value ? 'true' : 'false',
      DateCellValue() => v.toString(),
      TimeCellValue() => v.toString(),
      DateTimeCellValue() => v.toString(),
      FormulaCellValue(:final formula) => formula,
    };
  }

  static void _applyField(
    Map<String, dynamic> doc,
    String field,
    Data? cell,
  ) {
    switch (field) {
      case 'itemName':
      case 'typeOfItem':
      case 'project':
      case 'custody':
      case 'location':
      case 'serialNo':
      case 'remarks':
        final v = _cellToString(cell).trim();
        if (v.isNotEmpty) doc[field] = v;
      case 'category':
        final v = _cellToString(cell).trim();
        if (v.isNotEmpty) doc[field] = v;
      case 'inventoryCode':
        final v = _cellToString(cell).trim();
        if (v.isNotEmpty) doc[field] = v;
      case 'status':
        final v = _cellToString(cell).trim().toLowerCase().replaceAll(' ', '_');
        if (v.isNotEmpty) {
          doc[field] = AssetStatus.all.contains(v) ? v : AssetStatus.active;
        }
      case 'purchaseValue':
      case 'farValue':
      case 'marketValue':
        final v = _parseNum(cell);
        if (v != null) doc[field] = v;
      case 'yearOfPurchase':
        final d = _parseDate(cell);
        if (d != null) {
          // Send a date-only string so jsonEncode can serialize it and the
          // backend can store it verbatim in the DATE column.
          doc[field] =
              '${d.year.toString().padLeft(4, '0')}-'
              '${d.month.toString().padLeft(2, '0')}-'
              '${d.day.toString().padLeft(2, '0')}';
        }
      case 'verified':
      case 'flaggedForInsurance':
        final b = _parseBool(cell);
        if (b != null) doc[field] = b;
    }
  }

  static double? _parseNum(Data? cell) {
    final v = cell?.value;
    if (v == null) return null;
    return switch (v) {
      IntCellValue(:final value) => value.toDouble(),
      DoubleCellValue(:final value) => value,
      BoolCellValue() => null,
      _ => double.tryParse(_cellToString(cell).trim()),
    };
  }

  static bool? _parseBool(Data? cell) {
    final v = cell?.value;
    if (v is BoolCellValue) return v.value;
    final s = _cellToString(cell).trim().toLowerCase();
    if (s.isEmpty) return null;
    if (s == 'yes' || s == 'y' || s == 'true' || s == '1') return true;
    if (s == 'no' || s == 'n' || s == 'false' || s == '0') return false;
    return null;
  }

  static DateTime? _parseDate(Data? cell) {
    final v = cell?.value;
    if (v is DateCellValue) return v.asDateTimeLocal();
    if (v is DateTimeCellValue) return v.asDateTimeLocal();
    final s = _cellToString(cell).trim();
    if (s.isEmpty) return null;
    final year = int.tryParse(s);
    if (year != null && year >= 1900 && year <= 2100) return DateTime(year);
    return DateTime.tryParse(s);
  }

}
