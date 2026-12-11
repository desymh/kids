import 'package:flutter/material.dart';

import '../core/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final StorageService _storage = StorageService();

  String _avatar = 'zaid';
  final TextEditingController _namaController = TextEditingController();
  String _savedName = '';
  bool _hasNameChanged = false;
  bool _musikLatar = true;
  bool _efekSuara = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _namaController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final avatar = await _storage.getAvatar();
    final nama = await _storage.getNama();
    final musik = await _storage.getMusikLatar();
    final efek = await _storage.getEfekSuara();
    if (!mounted) return;
    setState(() {
      _avatar = avatar;
      _namaController.text = nama;
      _savedName = nama;
      _hasNameChanged = false;
      _musikLatar = musik;
      _efekSuara = efek;
      _isLoading = false;
    });
  }

  Future<void> _simpanProfil() async {
    if (!_hasNameChanged) return;
    await _storage.setAvatar(_avatar);
    await _storage.setNama(_namaController.text.trim());
    await _storage.setRegistered(_namaController.text.trim().isNotEmpty);
    if (!mounted) return;
    setState(() {
      _savedName = _namaController.text.trim();
      _hasNameChanged = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nama tersimpan!')),
    );
  }

  Future<void> _resetSemua() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E7),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF5D3A1A), width: 3),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Mulai dari Awal?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF4E342E),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Semua progres, bintang, dan kunci pulau akan dihapus. Nyawa & koin kembali ke awal.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF5D4037)),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4E342E),
                        side: const BorderSide(color: Color(0xFF5D3A1A)),
                        minimumSize: const Size(double.infinity, 44),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE53935),
                        foregroundColor: Colors.white,
                        elevation: 6,
                        shadowColor: const Color(0xFFC23B2A),
                        minimumSize: const Size(double.infinity, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side:
                              const BorderSide(color: Color(0xFFC23B2A), width: 2.5),
                        ),
                      ),
                      child: const Text(
                        'Ya, Reset',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true && mounted) {
      await _storage.resetSemuaProgres();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progres direset! Mulai dari awal.')),
      );
      Navigator.of(context).pop();
    }
  }

  Widget _avatarCard(String id, String label, String asset) {
    final isActive = _avatar == id;
    return GestureDetector(
      onTap: () => setState(() => _avatar = id),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? const Color(0xFFF9A825) : const Color(0xFF5D3A1A),
            width: isActive ? 4 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              offset: const Offset(0, 4),
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(
                asset,
                width: 72,
                height: 72,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 72,
                  height: 72,
                  color: const Color(0xFFE6F5EE),
                  child: const Icon(Icons.person, size: 36),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: Color(0xFF4E342E),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gameToggle(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
    Color color,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF5D3A1A), width: 1.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: value ? color : Colors.grey.shade300,
              shape: BoxShape.circle,
            ),
            child: Icon(
              value ? Icons.check : Icons.close,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF4E342E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: color,
            trackColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? color.withValues(alpha: 0.5)
                  : Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _gameButton({
    required String label,
    required Color color,
    required Color borderColor,
    required VoidCallback onPressed,
    bool enabled = true,
  }) {
    return ElevatedButton(
      onPressed: enabled ? onPressed : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: enabled ? color : Colors.grey.shade400,
        foregroundColor: enabled ? Colors.white : Colors.grey.shade700,
        elevation: enabled ? 6 : 0,
        shadowColor: enabled ? color.withValues(alpha: 0.4) : Colors.transparent,
        minimumSize: const Size(double.infinity, 48),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: enabled ? borderColor : Colors.grey.shade500, width: 2.5),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, size: 32),
                    color: const Color(0xFF5D3A1A),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Kembali',
                  ),
                  const Expanded(
                    child: Text(
                      'PENGATURAN',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF4E342E),
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 16),
              // Perkamen card
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E7),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: const Color(0xFF5D3A1A),
                    width: 3.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x66000000),
                      offset: Offset(0, 6),
                      blurRadius: 0,
                    ),
                    BoxShadow(
                      color: Color(0x33000000),
                      offset: Offset(0, 10),
                      blurRadius: 18,
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 2 columns: left = profil, right = suara + tentang
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left column: Profil
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Profil',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF4E342E),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _avatarCard(
                                        'zaid', 'Zaid',
                                        'assets/images/avatar_zaid.png'),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _avatarCard(
                                        'aisyah', 'Aisyah',
                                        'assets/images/avatar_aisyah.png'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: const Color(0xFF5D3A1A),
                                      width: 1.5),
                                ),
                                  child: TextField(
                                    controller: _namaController,
                                    onChanged: (value) {
                                      setState(() {
                                        _hasNameChanged =
                                            value.trim().isNotEmpty &&
                                            value.trim() != _savedName;
                                      });
                                    },
                                    decoration: const InputDecoration(
                                    hintText: 'Nama Panggilan',
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.all(14),
                                    hintStyle: TextStyle(
                                      color: Color(0xFF8D6E63),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF4E342E),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _gameButton(
                                label: 'SIMPAN',
                                color: const Color(0xFF4CAF50),
                                borderColor: const Color(0xFF2E7D32),
                                onPressed: _simpanProfil,
                                enabled: _hasNameChanged,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Right column: Suara Game + Tentang & Reset
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Suara Game',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF4E342E),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _gameToggle(
                                'Musik Latar',
                                'Nyanyian petualangan',
                                _musikLatar,
                                (v) async {
                                  setState(() => _musikLatar = v);
                                  await _storage.setMusikLatar(v);
                                },
                                const Color(0xFF2196F3),
                              ),
                              const SizedBox(height: 12),
                              _gameToggle(
                                'Efek Suara',
                                'Ketukan & lompatan',
                                _efekSuara,
                                (v) async {
                                  setState(() => _efekSuara = v);
                                  await _storage.setEfekSuara(v);
                                },
                                const Color(0xFF009688),
                              ),
                              const SizedBox(height: 24),
                              const Text(
                                'Tentang QalbuKids',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF4E342E),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: const Color(0xFF5D3A1A),
                                      width: 1.5),
                                ),
                                child: const Text(
                                  'QalbuKids v1.0\nBelajar Kitab Safinatun Najah Sambil Berpetualang',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: Color(0xFF5D4037),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              _gameButton(
                                label: 'MULAI DARI AWAL (RESET)',
                                color: const Color(0xFFE53935),
                                borderColor: const Color(0xFFC23B2A),
                                onPressed: _resetSemua,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
