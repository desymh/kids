import 'package:flutter/material.dart';

class AdventureStartBanner extends StatelessWidget {
  final int pulauId;
  final String namaPulau;
  final VoidCallback onStart;
  final VoidCallback onBack;

  const AdventureStartBanner({
    super.key,
    required this.pulauId,
    required this.namaPulau,
    required this.onStart,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isLandscape = screenWidth > screenHeight;
    final bannerWidth = isLandscape ? screenWidth * 0.85 : screenWidth * 0.92;
    final bannerHeight = isLandscape ? screenHeight * 0.75 : screenHeight * 0.6;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: bannerWidth,
        maxHeight: bannerHeight,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Main wooden banner background
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              // Wood texture gradient
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF8B5E3C),
                  const Color(0xFF6B4423),
                  const Color(0xFF5D3A1A),
                ],
                stops: const [0.0, 0.6, 1.0],
              ),
              // 3D border effect
              border: Border.all(
                color: const Color(0xFF3D2817),
                width: 4,
              ),
              boxShadow: [
                // Deep shadow for 3D effect
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                  spreadRadius: 2,
                ),
                // Inner highlight (top)
                BoxShadow(
                  color: const Color(0xFFB8860B).withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, -4),
                  spreadRadius: -2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top decorative strip with island label
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFD4A843),
                          const Color(0xFFB8860B),
                          const Color(0xFF8B6914),
                        ],
                      ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 3 Star indicators
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(3, (index) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: _buildStar(index),
                            );
                          }),
                        ),
                        const SizedBox(height: 4),
                        // Island label
                        Text(
                          'PULAU $pulauId',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF3D2817),
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Main content area
                  Flexible(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isLandscape ? 24 : 32,
                        isLandscape ? 16 : 24,
                        isLandscape ? 24 : 32,
                        isLandscape ? 16 : 24,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Island name with game-style typography
                          _buildGameTitle(namaPulau, isLandscape),
                          const SizedBox(height: 10),
                          // Subtitle
                          Text(
                            'Kumpulkan koin, hindari rintangan,\ndan buka gerbang menuju kemenangan!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: isLandscape ? 13 : 15,
                              color: const Color(0xFFF5E6D3),
                              height: 1.3,
                              fontWeight: FontWeight.w600,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  offset: const Offset(0, 1),
                                  blurRadius: 2,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Action buttons row
                          _buildActionButtons(isLandscape),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Decorative corner accents (top-left and top-right)
          Positioned(
            top: -8,
            left: -8,
            child: _CornerAccent(isLeft: true),
          ),
          Positioned(
            top: -8,
            right: -8,
            child: _CornerAccent(isLeft: false),
          ),
          // Bottom rope/string decoration
          Positioned(
            bottom: -6,
            left: 0,
            right: 0,
            child: _BottomRope(),
          ),
        ],
      ),
    );
  }

  Widget _buildStar(int index) {
    // For now, all stars are "earned" - in real game this would check progress
    final earned = true;
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: earned
              ? [
                  const Color(0xFFFFF3B0),
                  const Color(0xFFFFD700),
                  const Color(0xFFFFA500),
                ]
              : [
                  Colors.grey[300]!,
                  Colors.grey[400]!,
                  Colors.grey[500]!,
                ],
        ),
        boxShadow: earned
            ? [
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.6),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Icon(
        Icons.star_rounded,
        color: earned ? const Color(0xFF8B6914) : Colors.grey[600],
        size: 18,
      ),
    );
  }

  Widget _buildGameTitle(String title, bool isLandscape) {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [
          Color(0xFFFFF8E7),
          Color(0xFFFFD700),
          Color(0xFFFFA500),
        ],
      ).createShader(bounds),
      child: Text(
        title.toUpperCase(),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: isLandscape ? 24 : 28,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          letterSpacing: 1.2,
          height: 1.1,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: 0.7),
              offset: const Offset(2, 3),
              blurRadius: 4,
            ),
            Shadow(
              color: const Color(0xFF8B5A2B).withValues(alpha: 0.8),
              offset: const Offset(-1, -1),
              blurRadius: 2,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(bool isLandscape) {
    final buttonHeight = isLandscape ? 56.0 : 64.0;
    final fontSize = isLandscape ? 16.0 : 18.0;

    return Row(
      children: [
        // KEMBALI button (secondary - orange/wooden)
        Expanded(
          child: _JuicyButton(
            text: '⬅ KEMBALI',
            icon: null,
            onPressed: onBack,
            height: buttonHeight,
            fontSize: fontSize,
            gradient: const LinearGradient(
              colors: [
                Color(0xFFE67E22),
                Color(0xFFD35400),
                Color(0xFFBA4A00),
              ],
            ),
            borderColor: const Color(0xFF8B3A00),
            shadowColor: const Color(0xFF8B3A00),
            textColor: Colors.white,
          ),
        ),
        const SizedBox(width: 16),
        // MULAI button (primary - green with shine)
        Expanded(
          child: _JuicyButton(
            text: '▶ MULAI',
            icon: null,
            onPressed: onStart,
            height: buttonHeight,
            fontSize: fontSize,
            gradient: const LinearGradient(
              colors: [
                Color(0xFF4CAF50),
                Color(0xFF2E8B57),
                Color(0xFF1B5E20),
              ],
            ),
            borderColor: const Color(0xFF1A5B3A),
            shadowColor: const Color(0xFF1A5B3A),
            textColor: Colors.white,
            hasShine: true,
          ),
        ),
      ],
    );
  }
}

class _CornerAccent extends StatelessWidget {
  final bool isLeft;

  const _CornerAccent({super.key, required this.isLeft});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: isLeft ? 0 : 3.14159 / 2,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFFD4A843),
              const Color(0xFFB8860B),
            ],
          ),
          border: Border.all(color: const Color(0xFF3D2817), width: 2),
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 4,
              offset: const Offset(2, 2),
            ),
          ],
        ),
        child: Center(
          child: Icon(
            Icons.star_rounded,
            color: const Color(0xFF3D2817),
            size: 16,
          ),
        ),
      ),
    );
  }
}

class _BottomRope extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 18,
      child: Center(
        child: Container(
          width: 60,
          height: 10,
          decoration: BoxDecoration(
            color: const Color(0xFF3D2817),
            borderRadius: BorderRadius.circular(5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 3,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JuicyButton extends StatefulWidget {
  final String text;
  final IconData? icon;
  final VoidCallback onPressed;
  final double height;
  final double fontSize;
  final Gradient gradient;
  final Color borderColor;
  final Color shadowColor;
  final Color textColor;
  final bool hasShine;

  const _JuicyButton({
    super.key,
    required this.text,
    this.icon,
    required this.onPressed,
    required this.height,
    required this.fontSize,
    required this.gradient,
    required this.borderColor,
    required this.shadowColor,
    required this.textColor,
    this.hasShine = false,
  });

  @override
  State<_JuicyButton> createState() => _JuicyButtonState();
}

class _JuicyButtonState extends State<_JuicyButton> with SingleTickerProviderStateMixin {
  late AnimationController _pressController;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) {
    if (_isPressed == pressed) return;
    setState(() => _isPressed = pressed);
    if (pressed) {
      _pressController.forward();
    } else {
      _pressController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) {
        _setPressed(false);
        widget.onPressed();
      },
      onTapCancel: () => _setPressed(false),
      child: AnimatedBuilder(
        animation: _pressController,
        builder: (context, child) {
          final pressScale = 1.0 - _pressController.value * 0.06;
          final pressOffsetY = _pressController.value * 4.0;
          return Transform.translate(
            offset: Offset(0, pressOffsetY),
            child: Transform.scale(
              scale: pressScale,
              child: Container(
                height: widget.height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: widget.gradient,
                  border: Border.all(
                    color: widget.borderColor,
                    width: 3,
                  ),
                  boxShadow: [
                    // Main 3D shadow (bottom)
                    BoxShadow(
                      color: widget.shadowColor.withValues(alpha: 0.6),
                      blurRadius: 0,
                      offset: Offset(0, 6 - pressOffsetY * 1.5),
                    ),
                    // Side shadows
                    BoxShadow(
                      color: widget.shadowColor.withValues(alpha: 0.3),
                      blurRadius: 2,
                      offset: const Offset(-2, 2),
                    ),
                    BoxShadow(
                      color: widget.shadowColor.withValues(alpha: 0.3),
                      blurRadius: 2,
                      offset: const Offset(2, 2),
                    ),
                    // Inner highlight (top)
                    if (!_isPressed)
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.15),
                        blurRadius: 0,
                        offset: const Offset(0, -2),
                      ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Shine overlay
                    if (widget.hasShine && !_isPressed)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.center,
                                colors: [
                                  Colors.white.withValues(alpha: 0.25),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    // Button text
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        widget.text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: widget.fontSize,
                          fontWeight: FontWeight.w900,
                          color: widget.textColor,
                          letterSpacing: 0.5,
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(alpha: 0.4),
                              offset: const Offset(0, 2),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
