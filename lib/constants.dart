// ============================================================================
// constants.dart
// ----------------------------------------------------------------------------
// Central place for all the fixed vocabularies used throughout the app.
// Keeping these here means the UI dropdowns, the backend queries, and the
// option defaults all agree on the exact same string values.
// ============================================================================

/// Backend vocabulary groups. Used to scope the editable option lists.
class Collections {
  /// The editable dropdown options. Each row is keyed by a `field` name and
  /// holds one `value` (see the `asset_options` table).
  static const String assetOptions = 'assetOptions';
}

/// Field keys for the user-editable dropdown options in the Add/Edit form.
class OptionFields {
  static const String category = 'category';
  static const String typeOfItem = 'typeOfItem';
  static const String project = 'project';
  static const String custody = 'custody';
  static const String location = 'location';
  static const String status = 'status';
}

/// Default values used to seed an option document the first time it is read.
class OptionDefaults {
  static List<String> defaultsFor(String field) {
    switch (field) {
      case OptionFields.category:
        return Categories.all;
      case OptionFields.typeOfItem:
        return const [
          'Laptop',
          'Desktop',
          'Camera',
          'Printer',
          'Monitor',
          'Other',
        ];
      case OptionFields.project:
        return Projects.all;
      case OptionFields.custody:
        return CustodyPartners.all;
      case OptionFields.location:
        return const ['Head Office', 'Field Office', 'IT Store', 'Other'];
      case OptionFields.status:
        return AssetStatus.all;
      default:
        return const [];
    }
  }
}

/// Asset categories (map to the NGO's paper register categories).
class Categories {
  static const List<String> all = [
    'Office Equipment',
    'Computer Equipment',
    'Furniture',
    'Other',
  ];
}

/// Asset lifecycle statuses.
class AssetStatus {
  static const String active = 'active';
  static const String lost = 'lost';
  static const String auctioned = 'auctioned';
  static const String removedFromAuction = 'removed_from_auction';

  // Statuses used by the Auction screen tabs.
  static const String pendingAuction = 'pending_auction';

  static const List<String> all = [
    active,
    lost,
    auctioned,
    removedFromAuction,
    pendingAuction,
  ];
}

/// User roles for permission logic.
class Roles {
  static const String admin = 'admin';
  static const String storekeeper = 'storekeeper';

  static const List<String> all = [admin, storekeeper];
}

/// Example common custody holders / partner orgs (for quick data entry).
class CustodyPartners {
  static const List<String> all = [
    'IT Store',
    'NRSP',
    'SRSO',
    'PPHI',
    'PRSP',
    'SRSP',
    'TRDP',
  ];
}

/// Common project names (suggestions for the Add/Edit form).
class Projects {
  static const List<String> all = [
    'PINS ER-2',
    'UNICEF ECW',
    'CORE Operations',
    'WASH Initiative',
    'Education Outreach',
  ];
}
