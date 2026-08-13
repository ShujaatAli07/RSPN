// ============================================================================
// screens/splash/splash_screen.dart
// ----------------------------------------------------------------------------
// Branded splash screen shown while the app boots. Pure presentation with no
// logic of its own, so it can be rendered before the app is ready. Uses the
// RSPN corporate palette (brand blue #005dac) with a staggered entrance
// animation and a faint blueprint grid that nods to the inventory/audit work
// the app does.
// ============================================================================

import 'package:flutter/material.dart';

/// Full-screen branded launch splash.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _anim(
    int begin,
    int end, {
    Curve curve = Curves.easeOutCubic,
  }) {
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(begin / 100, end / 100, curve: curve),
    );
  }

  /// Fades and gently rises the child in over the given animation window.
  Widget _fadeSlide(int begin, int end, Widget child) {
    return FadeTransition(
      opacity: _anim(begin, end),
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
            .animate(_anim(begin, end)),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1269CE), Color(0xFF005dac), Color(0xFF003061)],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Blueprint grid backdrop
              Positioned.fill(
                child: CustomPaint(painter: _GridPainter()),
              ),
              // Soft glow accents for depth
              Positioned(
                top: -160,
                right: -120,
                child: _Glow(size: 400, opacity: 0.10),
              ),
              Positioned(
                bottom: -180,
                left: -140,
                child: _Glow(size: 420, opacity: 0.08),
              ),
              Positioned.fill(
                child: Center(child: _Glow(size: 460, opacity: 0.06)),
              ),
              // Brand content
              Center(child: _buildBrand()),
              // Status footer
              Positioned(
                left: 0,
                right: 0,
                bottom: 28,
                child: _buildFooter(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrand() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _fadeSlide(0, 45, _buildLogo()),
        const SizedBox(height: 30),
        _fadeSlide(20, 55, _buildWordmark()),
        const SizedBox(height: 24),
        _fadeSlide(40, 70, _buildTagline()),
      ],
    );
  }

  Widget _buildLogo() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ScaleTransition(
          scale: Tween<double>(begin: 0.78, end: 1.0).animate(
            CurvedAnimation(
              parent: _controller,
              curve: const Interval(0, 0.45, curve: Curves.easeOutBack),
            ),
          ),
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: const Icon(Icons.inventory_2, size: 48, color: Colors.white),
          ),
        ),
        // Verified badge, pops in after the logo settles
        Positioned(
          right: -8,
          bottom: -8,
          child: FadeTransition(
            opacity: _anim(45, 70),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0, end: 1).animate(
                CurvedAnimation(
                  parent: _controller,
                  curve: const Interval(0.45, 0.7, curve: Curves.easeOutBack),
                ),
              ),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.20),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check,
                  size: 17,
                  color: Color(0xFF005dac),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWordmark() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          // Balances the trailing letter spacing so the mark stays centered.
          padding: const EdgeInsets.only(left: 8),
          child: Text(
            'RSPN',
            style: TextStyle(
              fontSize: 42,
              height: 1.0,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(left: 5),
          child: Text(
            'ASSET MANAGEMENT',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 5,
              color: Colors.white.withValues(alpha: 0.92),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTagline() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 1,
          color: Colors.white.withValues(alpha: 0.5),
        ),
        const SizedBox(width: 12),
        Text(
          'MANAGE  ·  TRACK  ·  VERIFY',
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 3,
            color: Colors.white.withValues(alpha: 0.78),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 34,
          height: 1,
          color: Colors.white.withValues(alpha: 0.5),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return _fadeSlide(
      30,
      65,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Preparing your workspace…',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'v0.1.0 · RSPN Asset Management',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.2,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// A faint blueprint grid drawn across the splash to echo the app's
/// inventory / audit purpose.
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    const step = 44.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A soft radial glow accent used to give the gradient depth.
class _Glow extends StatelessWidget {
  final double size;
  final double opacity;

  const _Glow({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Colors.white.withValues(alpha: opacity),
            Colors.white.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}
