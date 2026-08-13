// ============================================================================
// screens/assets/asset_list_screen.dart
// ----------------------------------------------------------------------------
// Searchable/filterable list of all IT assets. Uses `StreamBuilder` with a
// live stream backed by the backend API (not a one-time fetch). Filters are
// applied server-side (exact-match fields) plus server-side free-text search.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_routes.dart';
import '../../models/asset.dart';
import '../../providers/asset_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';

class AssetListScreen extends StatefulWidget {
  const AssetListScreen({super.key});

  @override
  State<AssetListScreen> createState() => _AssetListScreenState();
}

class _AssetListScreenState extends State<AssetListScreen> {
  AssetFilter _filter = const AssetFilter();
  final _searchController = TextEditingController();
  bool _isGridView = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assets'),
        actions: [
          IconButton(
            tooltip: _isGridView ? 'List view' : 'Grid view',
            icon: Icon(
              _isGridView ? Icons.view_list_outlined : Icons.grid_view,
            ),
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () => _showExtraActions(context),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: StreamBuilder<List<Asset>>(
              stream: assets.streamAssets(filter: _filter),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final list = snapshot.data!;
                if (list.isEmpty) {
                  return const EmptyState(message: 'No assets found');
                }
                return _isGridView
                    ? _buildAssetGrid(list)
                    : _buildAssetList(list);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() {
                _filter = _filter.copyWith(search: v);
              }),
              decoration: InputDecoration(
                hintText: 'Search by Name, Code, Serial',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(
                            () => _filter = _filter.copyWith(search: ''),
                          );
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            icon: Badge(
              isLabelVisible: _filter.hasFilters,
              child: const Icon(Icons.filter_list),
            ),
            onPressed: () => _showFilterSheet(context),
          ),
        ],
      ),
    );
  }

  Widget _buildAssetGrid(List<Asset> assets) {
    final isWide = MediaQuery.of(context).size.width >= 700;
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 3 : 1,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: isWide ? 1.1 : 1.6,
      ),
      itemCount: assets.length,
      itemBuilder: (context, i) {
        final asset = assets[i];
        return AssetCard(
          asset: asset,
          onTap: () => AppNavigator.to(
            context,
            AppRoutes.assetDetail,
            arguments: asset.id,
          ),
        );
      },
    );
  }

  Widget _buildAssetList(List<Asset> assets) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: assets.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final asset = assets[i];
        return AssetListTile(
          asset: asset,
          onTap: () => AppNavigator.to(
            context,
            AppRoutes.assetDetail,
            arguments: asset.id,
          ),
        );
      },
    );
  }

  /// Bottom-sheet filter form.
  void _showFilterSheet(BuildContext context) async {
    final result = await showModalBottomSheet<AssetFilter>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(filter: _filter),
    );
    if (result != null && mounted) {
      setState(() => _filter = result);
    }
  }

  void _showExtraActions(BuildContext context) {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isAdmin)
              ListTile(
                leading: const Icon(Icons.table_view_outlined),
                title: const Text('Import from Excel'),
                onTap: () {
                  Navigator.pop(ctx);
                  AppNavigator.to(context, AppRoutes.assetImport);
                },
              ),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('Missing Items'),
              onTap: () {
                Navigator.pop(ctx);
                AppNavigator.to(context, AppRoutes.missingItems);
              },
            ),
            ListTile(
              leading: const Icon(Icons.shield_outlined),
              title: const Text('For Insurance'),
              onTap: () {
                Navigator.pop(ctx);
                AppNavigator.to(context, AppRoutes.insurance);
              },
            ),
            ListTile(
              leading: const Icon(Icons.gavel),
              title: const Text('Auction'),
              onTap: () {
                Navigator.pop(ctx);
                AppNavigator.to(context, AppRoutes.auction);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom-sheet filter form.
class _FilterSheet extends StatefulWidget {
  final AssetFilter filter;

  const _FilterSheet({required this.filter});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _category;
  late String? _typeOfItem;
  late String? _project;
  late String? _custody;
  late String? _location;
  late bool? _verified;

  @override
  void initState() {
    super.initState();
    _category = widget.filter.category;
    _typeOfItem = widget.filter.typeOfItem;
    _project = widget.filter.project;
    _custody = widget.filter.custody;
    _location = widget.filter.location;
    _verified = widget.filter.verified;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Filters', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          DropdownButtonFormField<String?>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: const [
              DropdownMenuItem(value: null, child: Text('All Categories')),
              DropdownMenuItem(
                value: 'Office Equipment',
                child: Text('Office Equipment'),
              ),
              DropdownMenuItem(
                value: 'Computer Equipment',
                child: Text('Computer Equipment'),
              ),
              DropdownMenuItem(value: 'Furniture', child: Text('Furniture')),
              DropdownMenuItem(value: 'Other', child: Text('Other')),
            ],
            onChanged: (v) => setState(() => _category = v),
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(labelText: 'Type of Item'),
            onChanged: (v) =>
                setState(() => _typeOfItem = v.isEmpty ? null : v),
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(labelText: 'Project'),
            onChanged: (v) => setState(() => _project = v.isEmpty ? null : v),
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(labelText: 'Custody'),
            onChanged: (v) => setState(() => _custody = v.isEmpty ? null : v),
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(labelText: 'Location'),
            onChanged: (v) => setState(() => _location = v.isEmpty ? null : v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<bool?>(
            initialValue: _verified,
            decoration: const InputDecoration(labelText: 'Verified Status'),
            items: const [
              DropdownMenuItem(value: null, child: Text('All')),
              DropdownMenuItem(value: true, child: Text('Verified')),
              DropdownMenuItem(value: false, child: Text('Not Verified')),
            ],
            onChanged: (v) => setState(() => _verified = v),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _category = null;
                      _typeOfItem = null;
                      _project = null;
                      _custody = null;
                      _location = null;
                      _verified = null;
                    });
                  },
                  child: const Text('Clear'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(
                      context,
                      AssetFilter(
                        category: _category,
                        typeOfItem: _typeOfItem,
                        project: _project,
                        custody: _custody,
                        location: _location,
                        verified: _verified,
                        search: widget.filter.search,
                      ),
                    );
                  },
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
