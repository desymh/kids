import 'package:flutter/material.dart';

class PanduanBermainDialog extends StatelessWidget {
  const PanduanBermainDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            child: Container(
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
                    offset: Offset(0, 12),
                    blurRadius: 24,
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5D76E),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFB48000),
                        width: 3,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x4D000000),
                          offset: Offset(0, 4),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                    child: const Text(
                      'PANDUAN BERMAIN',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF6D3B00),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _RuleCard(
                    icon: '📖',
                    title: 'Menu Belajar',
                    text:
                        'Baca materi Kitab Safinatun Najah untuk klaim +2 ❤️ Nyawa (1× per sub-bab).',
                  ),
                  const SizedBox(height: 10),
                  _RuleCard(
                    icon: '🏃',
                    title: 'Jalan & Lompat 2×',
                    text:
                        'Gunakan tombol arah untuk berlari dan ketuk Lompat hingga 2× di udara untuk melewati batu & kepiting.',
                  ),
                  const SizedBox(height: 10),
                  _RuleCard(
                    icon: '⚡',
                    title: 'Energi & Nyawa',
                    text:
                        'Tabrak rintangan mengurangi -1 ⚡ Energi (ambil petir ⚡ untuk isi ulang). Jawab benar +1 ❤️, salah -1 ❤️.',
                  ),
                  const SizedBox(height: 10),
                  _RuleCard(
                    icon: '🚩',
                    title: '6 Pos Ilmu',
                    text:
                        'Selesaikan 18 soal di 6 Pos untuk meraih 1–3 Bintang (minimal 1 Bintang untuk lanjut).',
                  ),
                  const SizedBox(height: 10),
                  _RuleCard(
                    icon: '🔑',
                    title: 'Susun Urutan Materi',
                    text:
                        'Susun urutan materi sesuai tema tiap pulau di gerbang akhir untuk mendapat Kunci Gerbang & buka pulau baru!',
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      elevation: 6,
                      shadowColor: const Color(0xFF2E7D32),
                      minimumSize: const Size(double.infinity, 52),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(
                          color: Color(0xFF2E7D32),
                          width: 2.5,
                        ),
                      ),
                    ),
                    child: const Text(
                      'MENGERTI!',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  final String icon;
  final String title;
  final String text;

  const _RuleCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF5D3A1A),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            offset: Offset(0, 4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFFFE082),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFF9A825),
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x4D000000),
                    offset: Offset(0, 3),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  icon,
                  style: const TextStyle(fontSize: 22),
                ),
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
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF4E342E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    text,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: Color(0xFF5D4037),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
