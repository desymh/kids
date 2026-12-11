import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/storage_service.dart';
import 'home_screen.dart';
import 'profile_setup_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const _backgroundColor = Color(0xFFE6F5EE);

  final StorageService _storage = StorageService();
  late final AnimationController _entryController;
  late final AnimationController _floatController;
  late final AnimationController _loadingController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _textRevealAnimation;
  late final Animation<double> _floatAnimation;
  Timer? _navigationTimer;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    unawaited(SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]));

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _loadingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _scaleAnimation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.elasticOut),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      ),
    );
    _textRevealAnimation = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.38, 0.92, curve: Curves.easeInOutCubic),
    );
    _floatAnimation = Tween<double>(begin: -5.0, end: 5.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    _entryController.forward();
    _floatController.repeat(reverse: true);
    _loadingController.forward();
    _navigationTimer = Timer(const Duration(seconds: 3), _navigate);
  }

  Future<void> _navigate() async {
    if (_navigating || !mounted) return;
    _navigating = true;
    final registered = await _storage.isRegistered();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            registered ? const HomeScreen() : const ProfileSetupScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _entryController.dispose();
    _floatController.dispose();
    _loadingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logoWidth = MediaQuery.sizeOf(context).width * 0.55;
    final logoHeight = logoWidth * 420 / 594;
    final loadingWidth = logoWidth.clamp(180.0, 260.0).toDouble();

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Stack(
        children: [
          Center(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: AnimatedBuilder(
                  animation: _floatAnimation,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, _floatAnimation.value),
                    child: child,
                  ),
                  child: SizedBox(
                    width: logoWidth,
                    height: logoHeight,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Image.asset(
                            'assets/images/logo_qalbukids.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        Positioned(
                          top: logoHeight * 0.60,
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: AnimatedBuilder(
                            key: const ValueKey('splash-text-reveal'),
                            animation: _textRevealAnimation,
                            builder: (context, child) => ClipRect(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: FractionallySizedBox(
                                  widthFactor: 1 - _textRevealAnimation.value,
                                  child: child,
                                ),
                              ),
                            ),
                            child: const ColoredBox(color: _backgroundColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: Center(
              child: AnimatedBuilder(
                animation: _loadingController,
                builder: (context, child) {
                  final progress = _loadingController.value;
                  final bob = math.sin(progress * math.pi * 10) * 3;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        key: const ValueKey('splash-loading-track'),
                        width: loadingWidth,
                        height: 52,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                height: 14,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD7CCC8),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFF8D5A2B),
                                    width: 2,
                                  ),
                                ),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: progress,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF66BB6A),
                                          Color(0xFF43A047),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 0,
                              bottom: 12,
                              child: const Text(
                                '🏁',
                                style: TextStyle(fontSize: 20),
                              ),
                            ),
                            Positioned(
                              left: progress * (loadingWidth - 36),
                              bottom: 10 + bob,
                              child: Transform.scale(
                                scaleX: -1,
                                child: const Text(
                                  '🏃',
                                  key: ValueKey('splash-loading-runner'),
                                  style: TextStyle(fontSize: 32),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Memuat Petualangan... ${(progress * 100).round()}%',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.teal[900],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
