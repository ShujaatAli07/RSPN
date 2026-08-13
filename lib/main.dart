// ============================================================================
// main.dart
// ----------------------------------------------------------------------------
// App entry point. Shows the branded splash screen while the app boots, then
// cross-fades into the app, which shows either the login screen or the main
// app shell based on the current auth state.
//
// ROUTING NOTE: This app uses named routes. The route table is defined in the
// [AppRoutes] class in lib/app_routes.dart.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_routes.dart';
import 'providers/auth_provider.dart';
import 'providers/asset_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/shell/app_shell.dart';
import 'screens/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppBootstrap());
}

/// Boot phase: keeps the branded splash on screen for a minimum display beat,
/// then cross-fades into the real app.
class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final started = DateTime.now();

    // Give the branded mark a minimum display time so fast launches don't
    // flash by, then hand off to the app.
    const minSplash = Duration(milliseconds: 1800);
    final elapsed = DateTime.now().difference(started);
    if (elapsed < minSplash) {
      await Future.delayed(minSplash - elapsed);
    }

    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RSPN Asset Management',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 650),
        switchInCurve: Curves.easeInOutCubic,
        switchOutCurve: Curves.easeInOutCubic,
        child: _ready
            ? const RspnApp(key: ValueKey('app'))
            : const SplashScreen(key: ValueKey('splash')),
      ),
    );
  }
}

/// Root widget: sets up providers and the named-route table.
class RspnApp extends StatelessWidget {
  const RspnApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // AuthProvider exposes the auth state + current user profile.
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        // AssetProvider exposes asset CRUD + query streams to the screens.
        ChangeNotifierProvider(create: (_) => AssetProvider()),
      ],
      child: MaterialApp(
        title: 'RSPN Asset Management',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        // NOTE: No `initialRoute` here. `home: AuthGate` is the single root
        // route so it can auto-swap between LoginScreen and AppShell based on
        // the auth state. Setting both `initialRoute` and `home` would push a
        // dedicated login route on top of the AuthGate, leaving the user stuck
        // on the login screen even after a successful sign-in.
        onGenerateRoute: AppRoutes.onGenerateRoute,
        home: const AuthGate(),
      ),
    );
  }
}

/// Shared Material 3 "Corporate Modernism" theme per DESIGN.md.
ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF1976D2), // Brand Blue
    primary: const Color(0xFF005dac),
    surface: const Color(0xFFf9f9ff),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: const Color(0xFFf9f9ff),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFf9f9ff),
      foregroundColor: Color(0xFF005dac),
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFe0e2ea)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF717783)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFc1c6d4)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF005dac), width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
  );
}

/// Decides login vs. shell based on the auth stream.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return auth.isLoading
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : auth.isAuthenticated
        ? const AppShell()
        : const LoginScreen();
  }
}
