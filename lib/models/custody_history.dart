// ============================================================================
// models/custody_history.dart
// ----------------------------------------------------------------------------
// A row in the `custody_history` MySQL table, served by the backend API as a
// JSON object. Each transfer appends a new row so the NGO keeps a full audit
// trail of who held each asset and where it was located.
// ============================================================================

/// A single custody-transfer history entry.
class CustodyHistory {
  final String id;
  final String fromCustody;
  final String toCustody;
  final String fromLocation;
  final String toLocation;
  final DateTime transferDate;
  final String recordedBy; // user name
  final String note;

  const CustodyHistory({
    required this.id,
    required this.fromCustody,
    required this.toCustody,
    required this.fromLocation,
    required this.toLocation,
    required this.transferDate,
    required this.recordedBy,
    this.note = '',
  });

  /// Builds a [CustodyHistory] from the API's JSON object.
  factory CustodyHistory.fromJson(Map<String, dynamic> data) {
    return CustodyHistory(
      id: data['id'] as String? ?? '',
      fromCustody: data['fromCustody'] as String? ?? '',
      toCustody: data['toCustody'] as String? ?? '',
      fromLocation: data['fromLocation'] as String? ?? '',
      toLocation: data['toLocation'] as String? ?? '',
      transferDate:
          DateTime.tryParse(data['transferDate'] as String? ?? '') ??
              DateTime.now(),
      recordedBy: data['recordedBy'] as String? ?? '',
      note: data['note'] as String? ?? '',
    );
  }

  /// Converts this entry to a JSON map for API writes.
  Map<String, dynamic> toJson() {
    return {
      'fromCustody': fromCustody,
      'toCustody': toCustody,
      'fromLocation': fromLocation,
      'toLocation': toLocation,
      'transferDate': transferDate.toIso8601String(),
      'recordedBy': recordedBy,
      'note': note,
    };
  }
}
