// ============================================================================
// services/form_print_service.dart
// ----------------------------------------------------------------------------
// Renders the RSPN "Equipment Handing / Taking Form" as a single-page PDF and
// sends it to the OS print dialog (used from the Asset Detail screen's Ctrl+P
// shortcut / Print button). The layout mirrors the NGO's paper form: the
// issuance table, the handover block, the recipient certification statement,
// and the return-of-asset section.
// ============================================================================

import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/asset.dart';

/// The user-editable values shown in the print dialog before rendering.
class HandingTakingFormData {
  final String handedOverByName;
  final String handedOverByTitle;
  final String receivedByName;
  final String receivedByTitle;
  final DateTime date;
  final String quantity;
  final String condition;

  const HandingTakingFormData({
    required this.handedOverByName,
    this.handedOverByTitle = '',
    required this.receivedByName,
    this.receivedByTitle = '',
    required this.date,
    this.quantity = '1',
    this.condition = '',
  });
}

/// Builds and prints the Equipment Handing / Taking Form PDF.
class FormPrintService {
  FormPrintService._();

  static const PdfColor _black = PdfColors.black;
  static const PdfColor _headerGrey = PdfColor.fromInt(0xFFd9d9d9);
  static const double _cellFont = 11;

  /// Generates the form as PDF bytes (A4, one page).
  static Future<Uint8List> buildFormPdf({
    required Asset asset,
    required HandingTakingFormData data,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.fromLTRB(
          20 * PdfPageFormat.mm,
          18 * PdfPageFormat.mm,
          20 * PdfPageFormat.mm,
          18 * PdfPageFormat.mm,
        ),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              _buildAssetTable(asset, data),
              pw.SizedBox(height: 12),
              _buildCertificationBlock(data),
              pw.SizedBox(height: 12),
              _buildDashedLine(),
              pw.SizedBox(height: 10),
              _buildReturnSection(asset),
              pw.SizedBox(height: 10),
              _buildReceivedByBlock(),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  /// Opens the OS print dialog with the rendered form.
  static Future<void> printForm({
    required Asset asset,
    required HandingTakingFormData data,
  }) async {
    final bytes = await buildFormPdf(asset: asset, data: data);
    await Printing.layoutPdf(
      name: 'Handing Taking Form - ${asset.inventoryCode}',
      onLayout: (_) async => bytes,
    );
  }

  // --------------------------------------------------------------------------
  // PDF building blocks
  // --------------------------------------------------------------------------

  static pw.Widget _buildHeader() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 4, bottom: 18),
          child: pw.Text(
            'Rural Support Programmes Network (RSPN)',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 26),
          child: pw.Text(
            'Equipment Handing / Taking Form',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              decoration: pw.TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // Section 1: Issuance table + handed-over block
  // --------------------------------------------------------------------------

  static pw.Widget _buildAssetTable(Asset asset, HandingTakingFormData data) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Table(
          border: _tborder(top: true, bottom: true, hInside: true, vInside: true),
          columnWidths: const {
            0: pw.FlexColumnWidth(7.0),
            1: pw.FlexColumnWidth(22.0),
            2: pw.FlexColumnWidth(37.0),
            3: pw.FlexColumnWidth(13.0),
            4: pw.FlexColumnWidth(21.0),
          },
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: _headerGrey),
              verticalAlignment: pw.TableCellVerticalAlignment.middle,
              children: [
                _cell('S. No.', bold: true, center: true),
                _cell('Asset Description', bold: true, center: true),
                _cell('Asset Code', bold: true, center: true),
                _cell('Quantity', bold: true, center: true),
                _cell('Condition\n(New/Used)', bold: true, center: true),
              ],
            ),
            pw.TableRow(
              verticalAlignment: pw.TableCellVerticalAlignment.middle,
              children: [
                _cell('01', bold: true, center: true, underline: true),
                _cell(asset.itemName),
                _cell(asset.inventoryCode),
                _cell(data.quantity, center: true),
                _cell(data.condition, bold: true),
              ],
            ),
          ],
        ),
        _twoColBlock(
          leftFlex: 29,
          rightFlex: 71,
          topBorder: false,
          left: _cell('Handed over by', bold: true, center: true),
          rightCells: [
            _cell('Name: ${data.handedOverByName}', bold: true),
            _cell('Title: ${data.handedOverByTitle}', bold: true),
          ],
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // Section 2: Recipient certification statement
  // --------------------------------------------------------------------------

  static pw.Widget _buildCertificationBlock(HandingTakingFormData data) {
    return _twoColBlock(
      leftFlex: 45,
      rightFlex: 55,
      left: _statement(
        'By signing this statement, I certify that I have received the '
        'item/equipment as mentioned above and I understand that, in case the '
        'asset issued to me is lost or damaged, I have to report immediately '
        'to Programme Officer IT, RSPN. In case of loss or physical damage to '
        "RSPN's asset(s), I will be liable as per Policy # 2.7 of RSPN's HR "
        'Policies and Procedures Manual.',
      ),
      rightCells: [
        _cell('Name: ${data.receivedByName}', bold: true),
        _cell('Title: ${data.receivedByTitle}', bold: true),
        _tallCell('Signature: ________________________', bold: true, height: 46),
        _tallCell(
          'Date: ${DateFormat('dd-MM-yyyy').format(data.date)}',
          bold: true,
          height: 30,
          top: true,
        ),
      ],
    );
  }

  static pw.Widget _buildDashedLine() {
    return pw.Text(
      '----------------------------------------------------------------------',
      textAlign: pw.TextAlign.center,
      style: pw.TextStyle(
        fontSize: _cellFont,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: 1,
      ),
    );
  }

  // --------------------------------------------------------------------------
  // Section 3: Return of asset + received-by block
  // --------------------------------------------------------------------------

  static pw.Widget _buildReturnSection(Asset asset) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Table(
          border: _tborder(top: true, bottom: true, hInside: false, vInside: false),
          columnWidths: const {0: pw.FlexColumnWidth(100.0)},
          children: [
            pw.TableRow(
              verticalAlignment: pw.TableCellVerticalAlignment.middle,
              children: [
                _cell('Return of Asset', bold: true, center: true, paddingV: 8),
              ],
            ),
          ],
        ),
        pw.Table(
          border: _tborder(top: false, bottom: true, hInside: true, vInside: true),
          columnWidths: const {
            0: pw.FlexColumnWidth(10.0),
            1: pw.FlexColumnWidth(30.0),
            2: pw.FlexColumnWidth(35.0),
            3: pw.FlexColumnWidth(25.0),
          },
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: _headerGrey),
              verticalAlignment: pw.TableCellVerticalAlignment.middle,
              children: [
                _cell('S. No.', bold: true, center: true),
                _cell('Asset Description', bold: true, center: true),
                _cell('Asset Code', bold: true, center: true),
                _cell('Condition\n(Working/Damaged)', bold: true, center: true),
              ],
            ),
            pw.TableRow(
              verticalAlignment: pw.TableCellVerticalAlignment.middle,
              children: [
                _cell('01', bold: true, center: true),
                _cell(asset.itemName),
                _cell(asset.inventoryCode),
                _cell(''),
              ],
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildReceivedByBlock() {
    return _twoColBlock(
      leftFlex: 30,
      rightFlex: 70,
      left: _cell('Received by\n(IT Representative)', bold: true, center: true),
      rightCells: [
        _cell('Name:', bold: true),
        _cell('Title:', bold: true),
        _tallCell('Signature: ________________________', bold: true, height: 46),
        _cell(
          'Date: ${DateFormat('dd-MM-yyyy').format(DateTime.now())}',
          bold: true,
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // Layout helpers
  // --------------------------------------------------------------------------

  static pw.BorderSide _side() =>
      const pw.BorderSide(color: PdfColors.black, width: 1);

  static pw.BorderSide _none() => pw.BorderSide.none;

  static pw.TableBorder _tborder({
    bool top = true,
    bool bottom = true,
    bool left = true,
    bool right = true,
    bool hInside = true,
    bool vInside = true,
  }) {
    return pw.TableBorder(
      top: top ? _side() : _none(),
      bottom: bottom ? _side() : _none(),
      left: left ? _side() : _none(),
      right: right ? _side() : _none(),
      horizontalInside: hInside ? _side() : _none(),
      verticalInside: vInside ? _side() : _none(),
    );
  }

  /// A two-column table: a left cell spanning the full block height and a
  /// stack of right cells separated by horizontal lines (emulates rowspan).
  static pw.Widget _twoColBlock({
    required int leftFlex,
    required int rightFlex,
    required pw.Widget left,
    required List<pw.Widget> rightCells,
    bool topBorder = true,
  }) {
    return pw.Table(
      border: _tborder(
        top: topBorder,
        bottom: true,
        hInside: true,
        vInside: true,
      ),
      columnWidths: {
        0: pw.FlexColumnWidth(leftFlex.toDouble()),
        1: pw.FlexColumnWidth(rightFlex.toDouble()),
      },
      children: [
        pw.TableRow(
          verticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: [
            left,
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < rightCells.length; i++) ...[
                  if (i > 0) pw.Container(height: 1, color: _black),
                  rightCells[i],
                ],
              ],
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _statement(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.justify,
        style: pw.TextStyle(fontSize: _cellFont, height: 1.4),
      ),
    );
  }

  static pw.Widget _cell(
    String text, {
    bool bold = false,
    bool center = false,
    bool underline = false,
    PdfColor? background,
    double paddingV = 5,
  }) {
    return pw.Container(
      padding: pw.EdgeInsets.symmetric(horizontal: 7, vertical: paddingV),
      decoration: background == null
          ? null
          : pw.BoxDecoration(color: background),
      child: pw.Text(
        text,
        textAlign: center ? pw.TextAlign.center : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: _cellFont,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          decoration: underline ? pw.TextDecoration.underline : pw.TextDecoration.none,
        ),
      ),
    );
  }

  static pw.Widget _tallCell(
    String text, {
    bool bold = false,
    required double height,
    bool top = false,
  }) {
    final content = pw.Text(
      text,
      style: pw.TextStyle(
        fontSize: _cellFont,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    );
    return pw.Container(
      height: height,
      padding: const pw.EdgeInsets.symmetric(horizontal: 7),
      child: top
          ? pw.Align(alignment: pw.Alignment.topLeft, child: content)
          : pw.Center(child: content),
    );
  }
}
