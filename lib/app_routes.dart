// ============================================================================
// app_routes.dart
// ----------------------------------------------------------------------------
// Central named-route table. The app uses `onGenerateRoute` so routes that
// need arguments (asset detail, form, custody transfer) can receive them via
// the `arguments` map. This keeps navigation consistent and easy to audit.
//
//   Navigator.pushNamed(context, AppRoutes.assetDetail, arguments: assetId)
//
// The main tab screens (dashboard, assets, verification) are hosted
// inside [AppShell], which switches tabs via an initialTab argument.
// ============================================================================

import 'package:flutter/material.dart';

import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/shell/app_shell.dart';
import 'screens/assets/asset_detail_screen.dart';
import 'screens/assets/asset_form_screen.dart';
import 'screens/assets/asset_import_screen.dart';
import 'screens/custody/custody_transfer_screen.dart';
import 'screens/missing/missing_items_screen.dart';
import 'screens/insurance/insurance_screen.dart';
import 'screens/auction/auction_screen.dart';

class AppRoutes {
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String dashboard = '/dashboard';
  static const String assetList = '/assets';
  static const String assetDetail = '/assets/detail';
  static const String assetForm = '/assets/form';
  static const String assetImport = '/assets/import';
  static const String custodyTransfer = '/assets/custody-transfer';
  static const String verification = '/verification';
  static const String missingItems = '/missing';
  static const String insurance = '/insurance';
  static const String auction = '/auction';

  /// Builds the route for a given [settings]. Fall back to the home shell.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;

    switch (settings.name) {
      case login:
        return _page(const LoginScreen(), settings);
      case register:
        return _page(const RegisterScreen(), settings);
      case home:
        return _page(const AppShell(), settings);
      case dashboard:
        return _page(const AppShell(initialTab: 0), settings);
      case assetList:
        return _page(const AppShell(initialTab: 1), settings);
      case assetDetail:
        // Expects an asset id string in arguments.
        final id = args as String? ?? '';
        return _page(AssetDetailScreen(assetId: id), settings);
      case assetForm:
        // Expects an optional Asset object in arguments (null = create).
        final asset = args as dynamic;
        return _page(AssetFormScreen(asset: asset), settings);
      case assetImport:
        return _page(const AssetImportScreen(), settings);
      case custodyTransfer:
        // Expects an Asset object in arguments.
        final asset = args as dynamic;
        return _page(CustodyTransferScreen(asset: asset), settings);
      case verification:
        return _page(const AppShell(initialTab: 2), settings);
      case missingItems:
        return _page(const MissingItemsScreen(), settings);
      case insurance:
        return _page(const InsuranceScreen(), settings);
      case auction:
        return _page(const AuctionScreen(), settings);
      default:
        return _page(const AppShell(initialTab: 0), settings);
    }
  }

  static MaterialPageRoute _page(Widget page, RouteSettings settings) {
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}

/// Convenience helper so screens can navigate by name.
class AppNavigator {
  static void to(BuildContext context, String route, {Object? arguments}) {
    Navigator.pushNamed(context, route, arguments: arguments);
  }

  static void pushReplacement(
    BuildContext context,
    String route, {
    Object? arguments,
  }) {
    Navigator.pushReplacementNamed(context, route, arguments: arguments);
  }
}
