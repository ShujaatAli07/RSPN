// Manual verification for lib/utils/xlsx_sanitizer.dart.
// Run: dart run tool/verify_sanitizer.dart
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:rspn/utils/xlsx_sanitizer.dart';
import 'package:xml/xml.dart';

void main() {
  // 1. Build a valid xlsx with the excel package.
  final excel = Excel.createExcel();
  final sheet = excel['Sheet1'];
  sheet.appendRow([TextCellValue('Item Name'), TextCellValue('Inventory Code')]);
  sheet.appendRow([TextCellValue('Laptop'), TextCellValue('CODE-001')]);
  final encoded = excel.encode();
  if (encoded == null) throw StateError('encode failed');
  final bytes = Uint8List.fromList(encoded);

  // 2. Inject a problematic custom numFmt with id 43 into styles.xml
  //    (mirrors the user's "List of RSPN IT Assets" file).
  final crafted = _injectBadNumFmt(bytes);
  try {
    Excel.decodeBytes(crafted);
    throw StateError('expected decode of crafted file to throw');
  } on Exception catch (e) {
    if (!e.toString().contains('numFmt')) rethrow;
    print('OK: crafted file throws as expected -> ${e.toString()}');
  }

  // 3. Sanitize and verify it decodes.
  final fixed = sanitizeXlsx(crafted);
  final decoded = Excel.decodeBytes(fixed);
  if (decoded.tables.isEmpty) throw StateError('no tables after sanitize');
  final rows = decoded.tables.values.first.rows;
  print('OK: sanitized file decodes, row count = ${rows.length}');

  // 4. Inspect the patched styles.xml.
  final archive = ZipDecoder().decodeBytes(fixed);
  final styles = archive.files.firstWhere((f) => f.name == 'xl/styles.xml');
  final styleDoc = XmlDocument.parse(utf8.decode(styles.content as List<int>));
  final numFmts = styleDoc.findAllElements('numFmt').toList();
  final badIds = numFmts
      .map((e) => int.parse(e.getAttribute('numFmtId')!))
      .where((id) => id < 164)
      .toList();
  if (badIds.isNotEmpty) {
    throw StateError('sanitizer left bad ids: $badIds');
  }
  print('OK: no numFmt ids below 164 remain');

  // 5. Verify references were remapped (the xf referencing 43 now points at
  //    the newly assigned id).
  final xfRefs = styleDoc
      .findAllElements('xf')
      .map((e) => int.parse(e.getAttribute('numFmtId') ?? '0'))
      .toList();
  print('OK: cellXf numFmtIds = $xfRefs');
  if (xfRefs.any((id) => id == 43)) {
    throw StateError('reference to 43 was not remapped');
  }
  print('ALL CHECKS PASSED');
}

Uint8List _injectBadNumFmt(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final styles = archive.files.firstWhere((f) => f.name == 'xl/styles.xml');
  final doc = XmlDocument.parse(utf8.decode(styles.content as List<int>));

  final numFmt = XmlElement(
    XmlName('numFmt'),
    [
      XmlAttribute(XmlName('numFmtId'), '43'),
      XmlAttribute(XmlName('formatCode'), '0.00E+00'),
    ],
  );

  var numFmts = doc.findAllElements('numFmts').firstOrNull;
  if (numFmts == null) {
    numFmts = XmlElement(
      XmlName('numFmts'),
      [XmlAttribute(XmlName('count'), '1')],
    );
    doc.rootElement.children.insert(0, numFmts);
  }
  numFmts.children.add(numFmt);

  // Make a cellXf reference the bad id too, so remapping is exercised.
  final xfs = doc.findAllElements('cellXfs').firstOrNull;
  if (xfs != null) {
    final xf = XmlElement(
      XmlName('xf'),
      [XmlAttribute(XmlName('numFmtId'), '43')],
    );
    xfs.children.add(xf);
  }

  final patched = utf8.encode(doc.toXmlString());
  final out = Archive();
  for (final f in archive.files) {
    if (!f.isFile) continue;
    if (f.name == 'xl/styles.xml') {
      out.addFile(ArchiveFile(f.name, patched.length, patched));
    } else {
      out.addFile(ArchiveFile(f.name, f.size, f.content));
    }
  }
  return Uint8List.fromList(ZipEncoder().encode(out)!);
}
