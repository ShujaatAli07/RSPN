// ============================================================================
// providers/asset_provider.dart
// ----------------------------------------------------------------------------
// A ChangeNotifier that exposes the AssetService streams to the screens via
// Provider. Screens use `context.watch<AssetProvider>().streamAssets(...)`
// directly with StreamBuilder. The underlying HTTP queries are wrapped in
// live streams; every successful mutation broadcasts a refresh signal so the
// active screens re-fetch and stay in sync (no manual reloads needed).
// ============================================================================

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/asset.dart';
import '../models/custody_history.dart';
import '../services/asset_service.dart';

// Re-export the filter type so screens can use it.
export '../services/asset_service.dart' show AssetFilter;

class AssetProvider extends ChangeNotifier {
  final AssetService _service = AssetService();

  /// Broadcast signal fired after any successful write so live streams
  /// re-fetch. (See services/live_query.dart.)
  final StreamController<void> _refresh = StreamController<void>.broadcast();

  // Failed-write state (e.g. a network error), surfaced to the UI.
  String? _error;
  bool _busy = false;

  String? get error => _error;
  bool get busy => _busy;

  @override
  void dispose() {
    _refresh.close();
    super.dispose();
  }

  Stream<void> get _refreshSignal => _refresh.stream;

  // --------------------------------------------------------------------------
  // Streams (delegated straight to the service)
  // --------------------------------------------------------------------------

  /// Streams all assets (for the dashboard) or a filtered list (for the list screen).
  Stream<List<Asset>> streamAssets({AssetFilter? filter}) {
    if (filter != null) {
      return _service.streamAssets(filter: filter, refresh: _refreshSignal);
    }
    return _service.streamAllAssets(refresh: _refreshSignal);
  }

  Stream<Asset> streamAsset(String id) =>
      _service.streamAsset(id, refresh: _refreshSignal);

  /// One-time fetch of a single asset (used before navigating to edit form).
  Future<Asset?> getAsset(String id) => _service.getAsset(id);

  Stream<List<CustodyHistory>> streamCustodyHistory(String assetId) =>
      _service.streamCustodyHistory(assetId, refresh: _refreshSignal);

  Stream<List<Asset>> streamMissingItems() =>
      _service.streamMissingItems(refresh: _refreshSignal);

  Stream<List<Asset>> streamInsuranceAssets() =>
      _service.streamInsuranceAssets(refresh: _refreshSignal);

  Stream<List<Asset>> streamAuctionAssets(String status) =>
      _service.streamAuctionAssets(status, refresh: _refreshSignal);

  Stream<List<Asset>> streamUnverifiedAssets() =>
      _service.streamUnverifiedAssets(refresh: _refreshSignal);

  Stream<List<String>> streamOptions(String field) =>
      _service.streamOptions(field, refresh: _refreshSignal);

  Stream<List<String>> streamCustodyOptions() =>
      _service.streamCustodyOptions(refresh: _refreshSignal);

  // --------------------------------------------------------------------------
  // Mutations (thin wrappers with busy/error state)
  // --------------------------------------------------------------------------

  Future<bool> createAsset(Map<String, dynamic> data) async {
    return _guard(() => _service.createAsset(data));
  }

  Future<bool> updateAsset(String id, Map<String, dynamic> data) async {
    return _guard(() => _service.updateAsset(id, data));
  }

  Future<bool> deleteAsset(String id) async {
    return _guard(() => _service.deleteAsset(id));
  }

  /// Bulk-imports a list of asset documents. Returns the number written, or 0
  /// with [error] set if the write failed.
  Future<int> importAssets(List<Map<String, dynamic>> docs) async {
    _error = null;
    _busy = true;
    notifyListeners();
    try {
      final imported = await _service.importAssets(docs);
      _refresh.add(null);
      return imported;
    } catch (e) {
      _error = e.toString();
      return 0;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> markVerified(String id, {bool verified = true}) async {
    return _guard(() => _service.markVerified(id, verified: verified));
  }

  Future<bool> setStatus(String id, String status) async {
    return _guard(() => _service.setStatus(id, status));
  }

  Future<bool> addOption(String field, String value) {
    return _guard(() => _service.addOption(field, value));
  }

  Future<bool> deleteOption(String field, String value) {
    return _guard(() => _service.deleteOption(field, value));
  }

  Future<bool> transferCustody({
    required String assetId,
    required String fromCustody,
    required String toCustody,
    required String fromLocation,
    required String toLocation,
    required String recordedBy,
    String note = '',
    DateTime? transferDate,
  }) async {
    return _guard(
      () => _service.transferCustody(
        assetId: assetId,
        fromCustody: fromCustody,
        toCustody: toCustody,
        fromLocation: fromLocation,
        toLocation: toLocation,
        recordedBy: recordedBy,
        note: note,
        transferDate: transferDate,
      ),
    );
  }

  /// Runs a mutation, setting busy/error state, broadcasting the refresh
  /// signal on success, and returning whether it succeeded.
  Future<bool> _guard(Future<void> Function() action) async {
    _error = null;
    _busy = true;
    notifyListeners();
    try {
      await action();
      _refresh.add(null);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
