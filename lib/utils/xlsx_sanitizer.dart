// ============================================================================
// utils/xlsx_sanitizer.dart
// ----------------------------------------------------------------------------
// Some Excel files write custom number formats with ids below 164 in
// `xl/styles.xml` (e.g. locale-specific built-in formats). The `excel`
// package refuses to read those and throws. This helper rewrites such files
// by renaming every offending id to a fresh id >= 164 while keeping every
// cell-style reference consistent, so the file can be decoded normally.
// ============================================================================

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Returns [bytes] with `xl/styles.xml` patched so that no custom number
/// format id is below 164. If the stylesheet has nothing to fix (or the file
/// has no stylesheet) the original bytes are returned unchanged.
Uint8List sanitizeXlsx(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);

  ArchiveFile? styles;
  for (final f in archive.files) {
    if (f.isFile && f.name == 'xl/styles.xml') {
      styles = f;
      break;
    }
  }
  if (styles == null) return bytes;

  final doc = XmlDocument.parse(utf8.decode(styles.content as List<int>));
  final numFmtElements = doc.findAllElements('numFmt').toList();

  final existingIds = <int>{};
  for (final el in numFmtElements) {
    final id = int.tryParse(el.getAttribute('numFmtId') ?? '');
    if (id != null) existingIds.add(id);
  }

  final remap = <int, int>{};
  var nextId = 164;
  for (final el in numFmtElements) {
    final id = int.tryParse(el.getAttribute('numFmtId') ?? '');
    if (id == null || id >= 164) continue;
    while (existingIds.contains(nextId)) {
      nextId++;
    }
    existingIds.add(nextId);
    remap[id] = nextId;
    el.setAttribute('numFmtId', '$nextId');
  }
  if (remap.isEmpty) return bytes;

  // Update every other reference to the renamed ids (cellXfs, dxfs, etc.).
  for (final node in doc.descendants) {
    if (node is XmlElement) {
      final id = int.tryParse(node.getAttribute('numFmtId') ?? '');
      if (id != null && remap.containsKey(id)) {
        node.setAttribute('numFmtId', '${remap[id]}');
      }
    }
  }

  final patchedStyles = utf8.encode(doc.toXmlString());
  final out = Archive();
  for (final f in archive.files) {
    if (!f.isFile) continue;
    if (f.name == 'xl/styles.xml') {
      out.addFile(ArchiveFile(f.name, patchedStyles.length, patchedStyles));
    } else {
      out.addFile(ArchiveFile(f.name, f.size, f.content));
    }
  }
  final encoded = ZipEncoder().encode(out);
  return encoded == null ? bytes : Uint8List.fromList(encoded);
}
