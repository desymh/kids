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
    return Center(
      child: SizedBox(
        width: 240,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdventureJuicyButton(
              key: const ValueKey('pause-resume'),
              label: 'LANJUTKAN',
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
    );
  }
}

class AdventureJuicyButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final Gradient gradient;
  final Color edgeColor;

  const AdventureJuicyButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.gradient,
    required this.edgeColor,
  });

  @override
  State<AdventureJuicyButton> createState() => _AdventureJuicyButtonState();
}

class _AdventureJuicyButtonState extends State<AdventureJuicyButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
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
          final pressOffsetY = _pressController.value * 4;
          return Transform.translate(
            offset: Offset(0, pressOffsetY),
            child: Transform.scale(
              scale: 1 - _pressController.value * 0.05,
              child: Container(
                width: double.infinity,
                height: 58,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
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
                          borderRadius: BorderRadius.circular(17),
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
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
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
