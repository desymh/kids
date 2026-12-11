import 'package:flutter/material.dart';

import 'adventure_pause_overlay.dart';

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
    return Material(
      type: MaterialType.transparency,
      child: Container(
        color: Colors.black54,
        child: Center(
        child: SizedBox(
          width: 240,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AdventureJuicyButton(
                key: const ValueKey('start-start'),
                label: 'MULAI',
                floatPhase: 0.15,
                onPressed: onStart,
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
                key: const ValueKey('start-exit'),
                label: 'KELUAR',
                floatPhase: 0.55,
                onPressed: onBack,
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
      ),
    );
  }
}
