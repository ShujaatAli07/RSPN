// ============================================================================
// models/asset.dart
// ----------------------------------------------------------------------------
// The `Asset` model maps 1:1 to a row in the `assets` MySQL table, served by
// the backend API as a JSON object. Field names match the NGO's existing paper
// register so the client can understand the data. All timestamps travel as
// ISO-8601 strings and are converted to `DateTime` for Flutter use.
// ============================================================================

/// A single IT asset record.
class Asset {
  final String id; // backend row id (as a string)
  final String
  category; // "Office Equipment" | "Computer Equipment" | "Furniture" | "Other"
  final String typeOfItem; // e.g. "Laptop", "Desktop", "Camera", "Printer"
  final String itemName; // e.g. "Lenovo ThinkBook 15, i7 11th Gen, 16GB"
  final String inventoryCode; // e.g. "RSPN/UNICEF/ECW/CE/007"
  final String serialNo;
  final String project; // e.g. "PINS ER-2", "UNICEF ECW"
  final String custody; // person name, "IT Store", or partner org
  final String location;
  final DateTime? yearOfPurchase;
  final double purchaseValue;
  final double farValue;
  final double? marketValue; // only set if flaggedForInsurance
  final bool flaggedForInsurance;
  final bool verified;
  final DateTime? lastVerifiedAt;
  final String
  status; // "active" | "lost" | "auctioned" | "removed_from_auction"
  final String remarks;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Optional depreciation tracking (straight-line method).
  final bool depreciationEnabled;
  final DateTime? depreciationStartDate; // when depreciation began
  final double usefulLifeYears; // depreciable lifespan in years
  final double salvageValue; // residual value at end of life

  const Asset({
    required this.id,
    required this.category,
    required this.typeOfItem,
    required this.itemName,
    required this.inventoryCode,
    required this.serialNo,
    required this.project,
    required this.custody,
    required this.location,
    this.yearOfPurchase,
    required this.purchaseValue,
    required this.farValue,
    this.marketValue,
    required this.flaggedForInsurance,
    required this.verified,
    this.lastVerifiedAt,
    required this.status,
    this.remarks = '',
    required this.createdAt,
    required this.updatedAt,
    this.depreciationEnabled = false,
    this.depreciationStartDate,
    this.usefulLifeYears = 0,
    this.salvageValue = 0,
  });

  /// Builds an [Asset] from the API's asset JSON object.
  factory Asset.fromJson(Map<String, dynamic> data) {
    return Asset(
      id: data['id'] as String? ?? '',
      category: data['category'] as String? ?? 'Other',
      typeOfItem: data['typeOfItem'] as String? ?? '',
      itemName: data['itemName'] as String? ?? '',
      inventoryCode: data['inventoryCode'] as String? ?? '',
      serialNo: data['serialNo'] as String? ?? '',
      project: data['project'] as String? ?? '',
      custody: data['custody'] as String? ?? '',
      location: data['location'] as String? ?? '',
      yearOfPurchase: _parseDate(data['yearOfPurchase']),
      purchaseValue: (data['purchaseValue'] as num?)?.toDouble() ?? 0,
      farValue: (data['farValue'] as num?)?.toDouble() ?? 0,
      marketValue: (data['marketValue'] as num?)?.toDouble(),
      flaggedForInsurance: data['flaggedForInsurance'] as bool? ?? false,
      verified: data['verified'] as bool? ?? false,
      lastVerifiedAt: _parseDate(data['lastVerifiedAt']),
      status: data['status'] as String? ?? 'active',
      remarks: data['remarks'] as String? ?? '',
      createdAt: _parseDate(data['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(data['updatedAt']) ?? DateTime.now(),
      depreciationEnabled: data['depreciationEnabled'] as bool? ?? false,
      depreciationStartDate: _parseDate(data['depreciationStartDate']),
      usefulLifeYears: (data['usefulLifeYears'] as num?)?.toDouble() ?? 0,
      salvageValue: (data['salvageValue'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Converts this [Asset] to a JSON map for API writes. `id`/`createdAt` are
  /// handled separately on create/update.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      'typeOfItem': typeOfItem,
      'itemName': itemName,
      'inventoryCode': inventoryCode,
      'serialNo': serialNo,
      'project': project,
      'custody': custody,
      'location': location,
      if (yearOfPurchase != null)
        'yearOfPurchase': yearOfPurchase!.toIso8601String(),
      'purchaseValue': purchaseValue,
      'farValue': farValue,
      'marketValue': marketValue,
      'flaggedForInsurance': flaggedForInsurance,
      'verified': verified,
      if (lastVerifiedAt != null)
        'lastVerifiedAt': lastVerifiedAt!.toIso8601String(),
      'status': status,
      'remarks': remarks,
      'depreciationEnabled': depreciationEnabled,
      if (depreciationStartDate != null)
        'depreciationStartDate': depreciationStartDate!.toIso8601String(),
      'usefulLifeYears': usefulLifeYears,
      'salvageValue': salvageValue,
    };
  }

  static DateTime? _parseDate(Object? v) {
    if (v is DateTime) return v;
    if (v is String && v.isNotEmpty) return DateTime.tryParse(v);
    return null;
  }

  /// Annual straight-line depreciation amount.
  double get annualDepreciation {
    if (!depreciationEnabled || usefulLifeYears <= 0) return 0;
    return (purchaseValue - salvageValue) / usefulLifeYears;
  }

  /// Current book value on [asOf] (defaults to today) using straight-line
  /// depreciation. Once the useful life elapses the value floors at the
  /// salvage value; before the start date it equals the purchase value.
  double depreciatedValue({DateTime? asOf}) {
    if (!depreciationEnabled || usefulLifeYears <= 0) return purchaseValue;
    final start = depreciationStartDate ?? yearOfPurchase ?? createdAt;
    final now = asOf ?? DateTime.now();
    final annual = annualDepreciation;
    if (annual <= 0) return purchaseValue;
    if (!now.isAfter(start)) return purchaseValue;
    final elapsedYears = now.difference(start).inDays / 365.0;
    final value = purchaseValue - annual * elapsedYears;
    if (value <= salvageValue) return salvageValue;
    return value;
  }

  /// Creates a copy of this asset with the given fields replaced.
  Asset copyWith({
    String? category,
    String? typeOfItem,
    String? itemName,
    String? inventoryCode,
    String? serialNo,
    String? project,
    String? custody,
    String? location,
    DateTime? yearOfPurchase,
    double? purchaseValue,
    double? farValue,
    double? marketValue,
    bool? flaggedForInsurance,
    bool? verified,
    DateTime? lastVerifiedAt,
    String? status,
    String? remarks,
    bool? depreciationEnabled,
    DateTime? depreciationStartDate,
    double? usefulLifeYears,
    double? salvageValue,
  }) {
    return Asset(
      id: id,
      category: category ?? this.category,
      typeOfItem: typeOfItem ?? this.typeOfItem,
      itemName: itemName ?? this.itemName,
      inventoryCode: inventoryCode ?? this.inventoryCode,
      serialNo: serialNo ?? this.serialNo,
      project: project ?? this.project,
      custody: custody ?? this.custody,
      location: location ?? this.location,
      yearOfPurchase: yearOfPurchase ?? this.yearOfPurchase,
      purchaseValue: purchaseValue ?? this.purchaseValue,
      farValue: farValue ?? this.farValue,
      marketValue: marketValue ?? this.marketValue,
      flaggedForInsurance: flaggedForInsurance ?? this.flaggedForInsurance,
      verified: verified ?? this.verified,
      lastVerifiedAt: lastVerifiedAt ?? this.lastVerifiedAt,
      status: status ?? this.status,
      remarks: remarks ?? this.remarks,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      depreciationEnabled:
          depreciationEnabled ?? this.depreciationEnabled,
      depreciationStartDate:
          depreciationStartDate ?? this.depreciationStartDate,
      usefulLifeYears: usefulLifeYears ?? this.usefulLifeYears,
      salvageValue: salvageValue ?? this.salvageValue,
    );
  }
}
