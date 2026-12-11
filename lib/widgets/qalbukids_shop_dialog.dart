import 'package:flutter/material.dart';

enum QalbuKidsShopItem {
  nyawaDariKoin,
  energiDariKoin,
  energiDariNyawa,
}

class QalbuKidsShopDialog extends StatelessWidget {
  final int koin;
  final int nyawa;
  final int energi;
  final ValueChanged<QalbuKidsShopItem> onExchange;

  const QalbuKidsShopDialog({
    super.key,
    required this.koin,
    required this.nyawa,
    required this.energi,
    required this.onExchange,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '🛒',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 34),
              ),
              const SizedBox(height: 8),
              const Text(
                'Toko Pertukaran',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF4E342E),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tukarkan harta kamu untuk bertahan di petualangan.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, height: 1.35),
              ),
              const SizedBox(height: 14),
              _ShopOption(
                label: '+1 ❤️ Nyawa (20 🪙 Koin)',
                enabled: koin >= 20,
                onTap: () => onExchange(QalbuKidsShopItem.nyawaDariKoin),
              ),
              const SizedBox(height: 10),
              _ShopOption(
                label: '+1 ⚡ Energi (50 🪙 Koin)',
                enabled: koin >= 50 && energi < 5,
                onTap: () => onExchange(QalbuKidsShopItem.energiDariKoin),
              ),
              const SizedBox(height: 10),
              _ShopOption(
                label: '+1 ⚡ Energi (3 ❤️ Nyawa)',
                enabled: nyawa >= 4 && energi < 5,
                onTap: () => onExchange(QalbuKidsShopItem.energiDariNyawa),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E8B57),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Tutup',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopOption extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _ShopOption({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: enabled ? Colors.white : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: enabled ? const Color(0xFF8D5A2B) : Colors.grey.shade400,
              width: 2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: enabled
                      ? const Color(0xFF4E342E)
                      : Colors.grey.shade600,
                ),
              ),
              if (!enabled)
                const Icon(
                  Icons.lock_rounded,
                  size: 18,
                  color: Colors.grey,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
