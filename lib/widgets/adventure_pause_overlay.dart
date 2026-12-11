import 'package:flutter/material.dart';

class AdventurePauseOverlay extends StatelessWidget {
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onExit;

  const AdventurePauseOverlay({
    super.key,
    required this.onResume,
    required this.onRestart,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: SizedBox(
        width: 240,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdventureJuicyButton(
              key: const ValueKey('pause-resume'),
              label: 'LANJUTKAN',
              floatPhase: 0.0,
              onPressed: onResume,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF62E86F),
                  Color(0xFF1FA84A),
                ],
              ),
              edgeColor: const Color(0xFF0F7A32),
            ),
            const SizedBox(height: 14),
            AdventureJuicyButton(
              key: const ValueKey('pause-restart'),
              label: 'MULAI ULANG',
              floatPhase: 0.33,
              onPressed: onRestart,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFE14D),
                  Color(0xFFFF9F1A),
                ],
              ),
              edgeColor: const Color(0xFFB85C00),
            ),
            const SizedBox(height: 14),
            AdventureJuicyButton(
              key: const ValueKey('pause-exit'),
              label: 'KELUAR',
              floatPhase: 0.66,
              onPressed: onExit,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFF9A8A),
                  Color(0xFFF2543F),
                ],
              ),
              edgeColor: const Color(0xFFC23B2A),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class AdventureJuicyButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final Gradient gradient;
  final Color edgeColor;
  final double floatPhase;

  const AdventureJuicyButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.gradient,
    required this.edgeColor,
    this.floatPhase = 0,
  });

  @override
  State<AdventureJuicyButton> createState() => _AdventureJuicyButtonState();
}

class _AdventureJuicyButtonState extends State<AdventureJuicyButton>
    with TickerProviderStateMixin {
  late final AnimationController _pressController;
  late final AnimationController _floatController;
  late final Animation<double> _floatAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _floatController = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: 1700 + (widget.floatPhase * 700).round(),
      ),
    );
    _floatAnimation = Tween<double>(begin: -7, end: 7).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );
    _floatController.value = widget.floatPhase.clamp(0.0, 1.0);
    _floatController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _pressController.dispose();
    _floatController.dispose();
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
        animation: Listenable.merge([_pressController, _floatController]),
        builder: (context, child) {
          final pressOffsetY = _pressController.value * 4;
          final floatOffsetY = _floatAnimation.value;
          final breathingScale = 0.97 + _floatController.value * 0.06;
          return Transform.translate(
            offset: Offset(0, floatOffsetY + pressOffsetY),
            child: Transform.scale(
              scale: breathingScale * (1 - _pressController.value * 0.05),
              child: Container(
                width: double.infinity,
                height: 58,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(50),
                  gradient: widget.gradient,
                  border: Border.all(
                    color: widget.edgeColor,
                    width: 3,
                  ),
                  boxShadow: [
                    if (!_isPressed)
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.18),
                        blurRadius: 0,
                        offset: const Offset(0, -2),
                      ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (!_isPressed)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(50),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.center,
                                colors: [
                                  Colors.white.withValues(alpha: 0.35),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    // Curved glossy shine in the upper-left corner
                    Positioned(
                      top: 5,
                      left: 22,
                      width: 64,
                      height: 20,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(50),
                          gradient: RadialGradient(
                            center: Alignment.topLeft,
                            radius: 1.4,
                            colors: [
                              Colors.white.withValues(alpha: 0.55),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Thin white rim light
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(50),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          decoration: TextDecoration.none,
                          letterSpacing: 1,
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(alpha: 0.35),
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
