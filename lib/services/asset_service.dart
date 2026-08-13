// ============================================================================
// services/asset_service.dart
// ----------------------------------------------------------------------------
// All HTTP reads/writes for the `assets` and `custody_history` MySQL tables
// (and the editable `asset_options` dropdown values) live here. The backend is
// an Express + MySQL API; the service translates its JSON responses into the
// app's models. Live queries are wrapped with `liveStream` so the screens keep
// using StreamBuilder while the underlying transport is request/response.
// ============================================================================

import '../constants.dart';
import '../models/asset.dart';
import '../models/custody_history.dart';
import 'api_client.dart';
import 'live_query.dart';

/// A snapshot of the current filter state for the Asset List screen.
class AssetFilter {
  final String? category;
  final String? typeOfItem;
  final String? project;
  final String? custody;
  final String? location;
  final bool? verified; // null = all, true = verified only, false = unverified
  final String
  search; // free-text search on inventoryCode / itemName / serialNo

  const AssetFilter({
    this.category,
    this.typeOfItem,
    this.project,
    this.custody,
    this.location,
    this.verified,
    this.search = '',
  });

  AssetFilter copyWith({
    String? category,
    String? typeOfItem,
    String? project,
    String? custody,
    String? location,
    bool? verified,
    String? search,
  }) {
    return AssetFilter(
      category: category ?? this.category,
      typeOfItem: typeOfItem ?? this.typeOfItem,
      project: project ?? this.project,
      custody: custody ?? this.custody,
      location: location ?? this.location,
      verified: verified ?? this.verified,
      search: search ?? this.search,
    );
  }

  bool get hasFilters =>
      category != null ||
      typeOfItem != null ||
      project != null ||
      custody != null ||
      location != null ||
      verified != null ||
      search.isNotEmpty;

  /// Query-string parameters for the backend list endpoint.
  Map<String, String> toQueryParameters() {
    return {
      'category': ?category,
      'typeOfItem': ?typeOfItem,
      'project': ?project,
      'custody': ?custody,
      'location': ?location,
      if (verified != null) 'verified': verified! ? 'true' : 'false',
      if (search.trim().isNotEmpty) 'search': search.trim(),
    };
  }
}

/// Talks to the backend asset endpoints. Stream methods require the provider's
/// `refresh` signal so they re-fetch after mutations.
class AssetService {
  final ApiClient _api;

  AssetService({ApiClient? api}) : _api = api ?? ApiClient.shared;

  // --------------------------------------------------------------------------
  // CREATE / UPDATE / DELETE
  // --------------------------------------------------------------------------

  /// Creates a new asset row and returns its id.
  Future<String> createAsset(Map<String, dynamic> data) async {
    final asset = await _api.post('/api/assets', data) as Map<String, dynamic>;
    return asset['id'] as String? ?? '';
  }

  /// Updates an existing asset row by id. Only the provided fields change.
  Future<void> updateAsset(String id, Map<String, dynamic> data) async {
    await _api.put('/api/assets/$id', data);
  }

  /// Deletes an asset row. NOTE: the UI hides this for non-admins and the
  /// backend enforces the role on registration.
  Future<void> deleteAsset(String id) async {
    await _api.delete('/api/assets/$id');
  }

  /// Bulk-imports many asset rows (upserted by inventory_code server-side).
  /// Returns the number of rows written.
  Future<int> importAssets(List<Map<String, dynamic>> docs) async {
    final data = await _api.post('/api/assets/bulk', {'docs': docs});
    return (data as Map<String, dynamic>)['imported'] as int? ?? 0;
  }

  /// Marks an asset as verified during a physical stock-take. When verified,
  /// the backend stamps `lastVerifiedAt` with the current server time.
  Future<void> markVerified(String id, {bool verified = true}) async {
    await _api.patch('/api/assets/$id/verify', {'verified': verified});
  }

  /// Sets the asset's lifecycle status (lost / auctioned / etc.).
  Future<void> setStatus(String id, String status) async {
    await _api.patch('/api/assets/$id/status', {'status': status});
  }

  // --------------------------------------------------------------------------
  // SINGLE DOCUMENT READS
  // --------------------------------------------------------------------------

  /// Streams a single asset by id (re-fetched on refresh for the Detail screen).
  Stream<Asset> streamAsset(String id, {required Stream<void> refresh}) {
    return liveStream<Asset>(
      refresh: refresh,
      fetch: () async {
        final data = await _api.get('/api/assets/$id') as Map<String, dynamic>;
        return Asset.fromJson(data);
      },
    );
  }

  /// One-time fetch of a single asset by id.
  Future<Asset?> getAsset(String id) async {
    try {
      final data = await _api.get('/api/assets/$id') as Map<String, dynamic>;
      return Asset.fromJson(data);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  // --------------------------------------------------------------------------
  // LIST READS (live streams for the list/dashboard screens)
  // --------------------------------------------------------------------------

  /// Streams a filtered list of assets. Exact-match filters and the free-text
  /// search are applied server-side via query parameters.
  Stream<List<Asset>> streamAssets({
    AssetFilter? filter,
    required Stream<void> refresh,
  }) {
    return liveStream<List<Asset>>(
      refresh: refresh,
      fetch: () async {
        final params = filter?.toQueryParameters() ?? <String, String>{};
        final data = await _api.get(
          '/api/assets${_queryString(params)}',
        ) as Map<String, dynamic>;
        return _decodeAssets(data);
      },
    );
  }

  /// Dashboard: all assets (grouped client-side by the screen).
  Stream<List<Asset>> streamAllAssets({required Stream<void> refresh}) {
    return streamAssets(filter: null, refresh: refresh);
  }

  /// Missing Items: assets with status == "lost".
  Stream<List<Asset>> streamMissingItems({required Stream<void> refresh}) {
    return liveStream<List<Asset>>(
      refresh: refresh,
      fetch: () async {
        final data = await _api.get(
          '/api/assets?status=${Uri.encodeQueryComponent(AssetStatus.lost)}',
        ) as Map<String, dynamic>;
        return _decodeAssets(data);
      },
    );
  }

  /// Insurance: assets flagged for insurance.
  Stream<List<Asset>> streamInsuranceAssets({required Stream<void> refresh}) {
    return liveStream<List<Asset>>(
      refresh: refresh,
      fetch: () async {
        final data = await _api.get(
          '/api/assets?flaggedForInsurance=true',
        ) as Map<String, dynamic>;
        return _decodeAssets(data);
      },
    );
  }

  /// Auction: assets in one of the auction statuses.
  Stream<List<Asset>> streamAuctionAssets(
    String status, {
    required Stream<void> refresh,
  }) {
    return liveStream<List<Asset>>(
      refresh: refresh,
      fetch: () async {
        final data = await _api.get(
          '/api/assets?status=${Uri.encodeQueryComponent(status)}',
        ) as Map<String, dynamic>;
        return _decodeAssets(data);
      },
    );
  }

  /// Verification: assets not yet verified (for the bulk stock-take screen).
  Stream<List<Asset>> streamUnverifiedAssets({required Stream<void> refresh}) {
    return liveStream<List<Asset>>(
      refresh: refresh,
      fetch: () async {
        final data = await _api.get(
          '/api/assets?verified=false',
        ) as Map<String, dynamic>;
        return _decodeAssets(data);
      },
    );
  }

  List<Asset> _decodeAssets(Map<String, dynamic> data) {
    final list = data['assets'] as List? ?? const [];
    return list
        .map((e) => Asset.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // --------------------------------------------------------------------------
  // EDITABLE OPTIONS (dropdown values for the Add/Edit form)
  // --------------------------------------------------------------------------

  /// Streams the current option values for a given [field]. If the backend has
  /// no stored values yet, the defaults from [OptionDefaults] are used so the
  /// form is never empty.
  Stream<List<String>> streamOptions(
    String field, {
    required Stream<void> refresh,
  }) {
    return liveStream<List<String>>(
      refresh: refresh,
      fetch: () async {
        final data = await _api.get(
          '/api/assets/options/${Uri.encodeComponent(field)}',
        ) as Map<String, dynamic>;
        final values = (data['values'] as List?)?.cast<String>() ?? <String>[];
        return values.isNotEmpty ? values : OptionDefaults.defaultsFor(field);
      },
    );
  }

  /// Streams every distinct custody holder, combining the values already in
  /// use by assets with the editable option list (computed server-side).
  Stream<List<String>> streamCustodyOptions({required Stream<void> refresh}) {
    return liveStream<List<String>>(
      refresh: refresh,
      fetch: () async {
        final data = await _api.get(
          '/api/assets/custody-options',
        ) as Map<String, dynamic>;
        final values = (data['values'] as List?)?.cast<String>() ?? <String>[];
        return values.isNotEmpty
            ? values
            : OptionDefaults.defaultsFor(OptionFields.custody);
      },
    );
  }

  /// Adds a new value to the option list for [field]. The backend uses an
  /// idempotent insert so the same value is never duplicated.
  Future<void> addOption(String field, String value) async {
    await _api.post('/api/assets/options/${Uri.encodeComponent(field)}', {
      'value': value,
    });
  }

  /// Removes a value from the option list for [field]. Values already used by
  /// existing assets are left untouched on those rows.
  Future<void> deleteOption(String field, String value) async {
    await _api.delete('/api/assets/options/${Uri.encodeComponent(field)}', {
      'value': value,
    });
  }

  // --------------------------------------------------------------------------
  // CUSTODY HISTORY
  // --------------------------------------------------------------------------

  /// Streams the custody history for a single asset (newest first).
  Stream<List<CustodyHistory>> streamCustodyHistory(
    String assetId, {
    required Stream<void> refresh,
  }) {
    return liveStream<List<CustodyHistory>>(
      refresh: refresh,
      fetch: () async {
        final data = await _api.get(
          '/api/assets/$assetId/custody-history',
        ) as Map<String, dynamic>;
        final list = data['history'] as List? ?? const [];
        return list
            .map((e) => CustodyHistory.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }

  /// Performs a custody transfer atomically on the backend: updates the
  /// asset's custody + location AND appends a history row in one transaction.
  Future<void> transferCustody({
    required String assetId,
    required String fromCustody,
    required String toCustody,
    required String fromLocation,
    required String toLocation,
    required String recordedBy,
    String note = '',
    DateTime? transferDate,
  }) async {
    await _api.post('/api/assets/$assetId/custody-transfer', {
      'fromCustody': fromCustody,
      'toCustody': toCustody,
      'fromLocation': fromLocation,
      'toLocation': toLocation,
      'recordedBy': recordedBy,
      'note': note,
      if (transferDate != null)
        'transferDate': transferDate.toIso8601String(),
    });
  }

  // --------------------------------------------------------------------------
  // Helpers
  // --------------------------------------------------------------------------

  static String _queryString(Map<String, String> params) {
    if (params.isEmpty) return '';
    final parts = params.entries
        .where((e) => e.value.isNotEmpty)
        .map(
          (e) =>
              '${Uri.encodeQueryComponent(e.key)}='
              '${Uri.encodeQueryComponent(e.value)}',
        )
        .join('&');
    return parts.isEmpty ? '' : '?$parts';
  }
}
