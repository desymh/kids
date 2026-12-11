import 'package:flutter/material.dart';

import '../core/storage_service.dart';

class TokoScreen extends StatefulWidget {
  const TokoScreen({super.key});

  @override
  State<TokoScreen> createState() => _TokoScreenState();
}

class _TokoScreenState extends State<TokoScreen> {
  final StorageService _storage = StorageService();
  int _koin = StorageService.defaultKoin;
  int _nyawa = StorageService.defaultNyawa;
  int _tabunganEnergi = 0;
  bool _buying = false;

  static const _results = <String>[
    '+1 ❤️ Nyawa',
    '+3 ❤️ Nyawa',
    '+5 ❤️ Nyawa',
    '+10 ❤️ Nyawa',
    '+1 ⚡ Energi Cadangan',
    '+3 ⚡ Energi Cadangan',
    '+5 ⚡ Energi Cadangan',
    '+1 ⚡ Energi Cadangan',
    '+3 ⚡ Energi Cadangan',
    '+2 ❤️ Nyawa',
  ];

  static const _prices = <String>[
    '20 🪙',
    '50 🪙',
    '80 🪙',
    '150 🪙',
    '50 🪙',
    '130 🪙',
    '210 🪙',
    '3 ❤️',
    '8 ❤️',
    '1 ⚡',
  ];

  static const _hemat = <String>[
    '',
    'HEMAT',
    'HEMAT',
    'SUPER HEMAT',
    '',
    'HEMAT',
    'SUPER HEMAT',
    '',
    'HEMAT',
    'Tukar Balik',
  ];

  static const _cardColors = <Color>[
    Color(0xFFB3E5FC), // biru langit
    Color(0xFFC8E6C9), // hijau mint
    Color(0xFFFFF9C4), // kuning hangat
    Color(0xFFF8BBD0), // merah muda
    Color(0xFFE1BEE7), // ungu lavender
    Color(0xFFFFE0B2), // oranye cerah
    Color(0xFFFFCDD2), // merah lembut
    Color(0xFFDCEDC8), // lime lembut
    Color(0xFFD7CCC8), // coklat muda
    Color(0xFFCFD8DC), // biru abu
  ];

  static const _borderColors = <Color>[
    Color(0xFF0288D1),
    Color(0xFF388E3C),
    Color(0xFFF9A825),
    Color(0xFFD81B60),
    Color(0xFF8E24AA),
    Color(0xFFEF6C00),
    Color(0xFFC62828),
    Color(0xFF689F38),
    Color(0xFF6D4C41),
    Color(0xFF546E7A),
  ];

  static Color _borderForIndex(int i) => _borderColors[i];

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  Future<void> _loadWallet() async {
    final koin = await _storage.getKoin();
    final nyawa = await _storage.getNyawa();
    final tabungan = await _storage.getTabunganEnergi();
    if (!mounted) return;
    setState(() {
      _koin = koin;
      _nyawa = nyawa;
      _tabunganEnergi = tabungan;
    });
  }

  bool _enabled(int index) {
    switch (index) {
      case 0:
        return _koin >= 20;
      case 1:
        return _koin >= 50;
      case 2:
        return _koin >= 80;
      case 3:
        return _koin >= 150;
      case 4:
        return _koin >= 50;
      case 5:
        return _koin >= 130;
      case 6:
        return _koin >= 210;
      case 7:
        return _nyawa >= 4;
      case 8:
        return _nyawa >= 9;
      case 9:
        return _tabunganEnergi >= 1;
      default:
        return false;
    }
  }

  Future<void> _buy(int index) async {
    if (_buying) return;
    if (!_enabled(index)) {
      await _showInsufficientDialog();
      return;
    }
    setState(() => _buying = true);
    switch (index) {
      case 0:
        _koin -= 20;
        _nyawa += 1;
        break;
      case 1:
        _koin -= 50;
        _nyawa += 3;
        break;
      case 2:
        _koin -= 80;
        _nyawa += 5;
        break;
      case 3:
        _koin -= 150;
        _nyawa += 10;
        break;
      case 4:
        _koin -= 50;
        _tabunganEnergi += 1;
        break;
      case 5:
        _koin -= 130;
        _tabunganEnergi += 3;
        break;
      case 6:
        _koin -= 210;
        _tabunganEnergi += 5;
        break;
      case 7:
        _nyawa -= 3;
        _tabunganEnergi += 1;
        break;
      case 8:
        _nyawa -= 8;
        _tabunganEnergi += 3;
        break;
      case 9:
        _tabunganEnergi -= 1;
        _nyawa += 2;
        break;
    }
    await _storage.setKoin(_koin);
    await _storage.setNyawa(_nyawa);
    await _storage.setTabunganEnergi(_tabunganEnergi);
    if (!mounted) return;
    setState(() => _buying = false);
    await _loadWallet();
    if (!mounted) return;
    await _showSuccessDialog(index);
  }

  Future<void> _showSuccessDialog(int index) async {
    final labels = <String>[
      'Nyawamu bertambah 1!',
      'Nyawamu bertambah 3!',
      'Nyawamu bertambah 5!',
      'Nyawamu bertambah 10!',
      'Tabungan Energimu bertambah 1!',
      'Tabungan Energimu bertambah 3!',
      'Tabungan Energimu bertambah 5!',
      'Tabungan Energimu bertambah 1!',
      'Tabungan Energimu bertambah 3!',
      'Nyawamu bertambah 2!',
    ];
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          '🎉 Berhasil!',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          labels[index],
          textAlign: TextAlign.center,
        ),
        actions: [
          Center(
            child: ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E8B57),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Mantap!'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showInsufficientDialog() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey('shop-insufficient-coins-dialog'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Opss! Saldo Tidak Cukup',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Color(0xFF8B6914),
          ),
        ),
        content: const Text(
          'Kumpulkan koin/nyawa/energi dari petualangan dulu ya! 🪙❤️⚡',
          textAlign: TextAlign.center,
        ),
        actions: [
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Mengerti',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF8B6914),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE6F5EE),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bg_menu_utama.png',
            key: const ValueKey('shop-background'),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Image.asset(
              'assets/images/bg_langit_masjid.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        key: const ValueKey('shop-back'),
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: 'Kembali',
                        color: const Color(0xFF355C55),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Toko',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF244B43),
                          ),
                        ),
                      ),
                      _HeaderSaldo(
                        koin: _koin,
                        nyawa: _nyawa,
                        tabunganEnergi: _tabunganEnergi,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Center(
                      child: SizedBox(
                        height: 185,
                        child: ListView.separated(
                          key: const ValueKey('shop-package-list'),
                          scrollDirection: Axis.horizontal,
                          physics: const ClampingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 8),
                          itemCount: _results.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 14),
                          itemBuilder: (_, index) {
                            return SizedBox(
                              width: 145,
                              child: _TokoCard(
                                key: ValueKey('shop-package-${index + 1}'),
                                result: _results[index],
                                price: _prices[index],
                                color: _cardColors[index],
                                borderColor: _borderForIndex(index),
                                tag: _hemat[index],
                                enabled: _enabled(index) && !_buying,
                                onTap: () => _buy(index),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderSaldo extends StatelessWidget {
  final int koin;
  final int nyawa;
  final int tabunganEnergi;

  const _HeaderSaldo({
    required this.koin,
    required this.nyawa,
    required this.tabunganEnergi,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Capsule(symbol: '🪙', value: '$koin', color: const Color(0xFFB7791F)),
        const SizedBox(width: 6),
        _Capsule(symbol: '❤️', value: '$nyawa', color: const Color(0xFFD64545)),
        const SizedBox(width: 6),
        _Capsule(
            symbol: '⚡', value: '$tabunganEnergi', color: const Color(0xFFF9A825)),
      ],
    );
  }
}

class _Capsule extends StatelessWidget {
  final String symbol;
  final String value;
  final Color color;

  const _Capsule({
    required this.symbol,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.16),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(symbol, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: Color(0xFF244B43),
            ),
          ),
        ],
      ),
    );
  }
}

class _TokoCard extends StatelessWidget {
  final String result;
  final String price;
  final Color color;
  final Color borderColor;
  final String tag;
  final bool enabled;
  final VoidCallback onTap;

  const _TokoCard({
    super.key,
    required this.result,
    required this.price,
    required this.color,
    required this.borderColor,
    required this.tag,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 26, 10, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border(
                bottom: BorderSide(color: borderColor, width: 6),
              ),
              boxShadow: [
                BoxShadow(
                  color: borderColor.withValues(alpha: 0.3),
                  blurRadius: 6,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Stack(
              children: [
                if (tag.isNotEmpty)
                  Positioned(
                    top: 4,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            color: borderColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                SizedBox.expand(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        result,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF4E342E),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        price,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF4E342E),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Tukar',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: borderColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WalletStatsRow extends StatelessWidget {
  final int coins;
  final int lives;
  final Key? coinsKey;
  final Key? livesKey;
  final double spacing;
  final int? tabunganEnergi;

  const WalletStatsRow({
    super.key,
    required this.coins,
    required this.lives,
    this.coinsKey,
    this.livesKey,
    this.spacing = 8,
    this.tabunganEnergi,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _WalletCapsule(
          key: coinsKey,
          symbol: '🪙',
          value: '$coins',
          color: const Color(0xFFB7791F),
        ),
        SizedBox(width: spacing),
        _WalletCapsule(
          key: livesKey,
          symbol: '❤️',
          value: '$lives',
          color: const Color(0xFFD64545),
        ),
        if (tabunganEnergi != null) ...[
          SizedBox(width: spacing),
          _WalletCapsule(
            symbol: '⚡',
            value: '$tabunganEnergi',
            color: const Color(0xFFF9A825),
          ),
        ],
      ],
    );
  }
}

class _WalletCapsule extends StatelessWidget {
  final String symbol;
  final String value;
  final Color color;

  const _WalletCapsule({
    super.key,
    required this.symbol,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.16),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(symbol, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Color(0xFF244B43),
            ),
          ),
        ],
      ),
    );
  }
}
