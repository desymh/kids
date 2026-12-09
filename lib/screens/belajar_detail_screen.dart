import 'package:flutter/material.dart';

import '../core/storage_service.dart';
import '../data/materi_data.dart';

const _emerald = Color(0xFF10B981);
const _wood = Color(0xFFD97706);
const _ink = Color(0xFF194D3B);
const _cream = Color(0xFFFFFDF5);

class BelajarDetailScreen extends StatefulWidget {
  final int babIndex;
  final Map<String, dynamic> bab;
  final String subId;

  const BelajarDetailScreen({
    super.key,
    required this.babIndex,
    required this.bab,
    required this.subId,
  });

  @override
  State<BelajarDetailScreen> createState() => _BelajarDetailScreenState();
}

class _BelajarDetailScreenState extends State<BelajarDetailScreen> {
  final StorageService _storage = StorageService();
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _completing = false;
  bool _claimed = false;

  @override
  void initState() {
    super.initState();
    _checkClaimStatus();
  }

  Future<void> _checkClaimStatus() async {
    if (widget.subId.isEmpty) return;
    final claimed = await _storage.isSubMateriClaimed(widget.subId);
    if (mounted) setState(() => _claimed = claimed);
  }

  List<Map<String, dynamic>> get _points =>
      MateriData.getItemsBySubId(widget.babIndex, widget.subId);

  int get _slideCount => 1 + _points.length;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_completing || _currentPage >= _slideCount - 1) return;
    _pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
  }

  void _previousPage() {
    if (_completing || _currentPage <= 0) return;
    _pageController.previousPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> _completeMaterial() async {
    if (_completing || _currentPage != _slideCount - 1) {
      return;
    }

    setState(() => _completing = true);
    try {
      final subId = widget.subId;
      final success = await _storage.claimSubMateriReward(subId);
      if (!success) {
        if (!mounted) return;
        setState(() => _completing = false);
        setState(() => _claimed = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hadiah untuk sub-materi ini sudah pernah diklaim.'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _completing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hadiah belum bisa disimpan. Coba lagi sebentar lagi.'),
        ),
      );
      return;
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final subBab = widget.bab['subBabs'] as List? ?? const [];
    final subBabData =
        subBab.whereType<Map>().firstWhere(
              (s) => s['subId'] == widget.subId,
              orElse: () => <String, dynamic>{},
            );
    final subTitle = subBabData['judul']?.toString() ?? 'Sub Materi';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bg_menu_utama.png',
            key: const ValueKey('materi-detail-background'),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Image.asset(
              'assets/images/bg_langit_masjid.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 640;
                final arrowSize = compact ? 44.0 : 62.0;
                final gap = compact ? 4.0 : 14.0;
                final boardPadding = compact ? 10.0 : 22.0;

                return Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 4 : 24,
                      vertical: 4,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: Row(
                        children: [
                          _ArrowButton(
                            key: const ValueKey(
                              'previous-material-button',
                            ),
                            icon: Icons.arrow_back_ios_new_rounded,
                            color: _emerald,
                            tooltip: 'Kartu sebelumnya',
                            enabled: _currentPage > 0 && !_completing,
                            onTap: _previousPage,
                            size: arrowSize,
                          ),
                          SizedBox(width: gap),
                          Expanded(
                            child: Container(
                              key: const ValueKey('materi-detail-board'),
                              margin: EdgeInsets.only(
                                bottom: compact ? 6 : 12,
                              ),
                              padding: EdgeInsets.all(boardPadding),
                              decoration: BoxDecoration(
                                color: _cream,
                                borderRadius: BorderRadius.circular(32),
                                border: Border.all(
                                  color: _emerald,
                                  width: 5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF7A5A20)
                                        .withValues(alpha: 0.30),
                                    offset: Offset(
                                      0,
                                      compact ? 6 : 10,
                                    ),
                                    blurRadius: 0,
                                  ),
                                  BoxShadow(
                                    color: const Color(0xFF173F32)
                                        .withValues(alpha: 0.20),
                                    offset: Offset(0, 16),
                                    blurRadius: 22,
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: PageView.builder(
                                      key: const ValueKey(
                                        'materi-page-view',
                                      ),
                                      controller: _pageController,
                                      onPageChanged: (index) {
                                        setState(() => _currentPage = index);
                                      },
                                      itemCount: _slideCount,
                                      itemBuilder: (context, slideIndex) {
                                        if (slideIndex == 0) {
                                          return _IntroductionSlide(
                                            key: const ValueKey(
                                              'materi-intro-slide',
                                            ),
                                            subTitle: subTitle,
                                            points: _points,
                                            compact: compact,
                                          );
                                        }
                                        final pointIndex = slideIndex - 1;
                                        return _PointSlide(
                                          key: ValueKey(
                                            'materi-point-slide-$pointIndex',
                                          ),
                                          point: _points[pointIndex],
                                          index: pointIndex,
                                          compact: compact,
                                        );
                                      },
                                    ),
                                  ),
                                  if (_currentPage == _slideCount - 1) ...[
                                    SizedBox(
                                      height: compact ? 8 : 12,
                                    ),
                                    _BoardFooter(
                                      completing: _completing,
                                      claimed: _claimed,
                                      onComplete: _completeMaterial,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: gap),
                          _ArrowButton(
                            key: const ValueKey('next-material-button'),
                            icon: Icons.arrow_forward_ios_rounded,
                            color: _wood,
                            tooltip: 'Kartu berikutnya',
                            enabled: _currentPage < _slideCount - 1 &&
                                !_completing,
                            onTap: _nextPage,
                            size: arrowSize,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: _ArrowButton(
                  key: const ValueKey('materi-detail-back-button'),
                  icon: Icons.arrow_back_rounded,
                  color: _emerald,
                  tooltip: 'Kembali ke daftar sub-materi',
                  enabled: true,
                  onTap: () => Navigator.pop(context),
                  size: 44,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardFooter extends StatelessWidget {
  final bool completing;
  final bool claimed;
  final VoidCallback onComplete;

  const _BoardFooter({
    required this.completing,
    required this.claimed,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        key: const ValueKey('complete-material-button'),
        onPressed: completing || claimed ? null : onComplete,
        style: ElevatedButton.styleFrom(
          backgroundColor: claimed ? const Color(0xFF9CB7AA) : _emerald,
          foregroundColor: Colors.white,
          elevation: 5,
          shadowColor: const Color(0xFF087A43),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        child: completing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_rounded, size: 23),
                  SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      claimed ? 'Sudah Diklaim ✅' : 'Klaim Hadiah (+2 ❤️ Nyawa)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;
  final double size;

  const _ArrowButton({
    super.key,
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: enabled ? color : const Color(0xFF9CB7AA),
        shape: const CircleBorder(),
        elevation: enabled ? 8 : 0,
        shadowColor: color.withValues(alpha: 0.55),
        child: IconButton(
          tooltip: tooltip,
          onPressed: enabled ? onTap : null,
          padding: EdgeInsets.zero,
          icon: Icon(
            icon,
            color: Colors.white,
            size: size * 0.42,
          ),
        ),
      ),
    );
  }
}

class _IntroductionSlide extends StatelessWidget {
  final String subTitle;
  final List<Map<String, dynamic>> points;
  final bool compact;

  const _IntroductionSlide({
    super.key,
    required this.subTitle,
    required this.points,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final poinTitles = points
        .map((p) {
          final raw = p['judulKartu']?.toString() ?? 'Poin';
          return raw.replaceFirst(RegExp(r'^\s*\d+\s*[.)-]\s*'), '').trim();
        })
        .toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: EdgeInsets.all(compact ? 8 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SlideTitle(
                title: subTitle,
                compact: compact,
              ),
              SizedBox(height: compact ? 12 : 20),
              if (poinTitles.isNotEmpty) ...[
                _InfoCard(
                  label: 'Isi Materi:',
                  text: poinTitles
                      .asMap()
                      .entries
                      .map((e) => '${e.key + 1}. ${e.value}')
                      .join('\n'),
                  color: const Color(0xFF6EC5F5),
                  compact: compact,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SlideTitle extends StatelessWidget {
  final String title;
  final bool compact;

  const _SlideTitle({required this.title, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: _ink,
        fontSize: compact ? 16 : 22,
        fontWeight: FontWeight.w900,
        height: 1.15,
      ),
    );
  }
}

class _ArabicCard extends StatelessWidget {
  final String text;
  final bool compact;

  const _ArabicCard({required this.text, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 14 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFCDEBDD),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF194D3B).withValues(alpha: 0.08),
            offset: const Offset(0, 5),
            blurRadius: 12,
          ),
        ],
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Text(
            text,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: const Color(0xFF173F32),
              fontSize: compact ? 23 : 30,
              fontWeight: FontWeight.w700,
              height: 1.85,
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String label;
  final String text;
  final Color color;
  final bool compact;

  const _InfoCard({
    required this.label,
    required this.text,
    required this.color,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 12 : 15),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.55), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: _ink,
              fontSize: compact ? 10 : 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
            ),
          ),
          SizedBox(height: compact ? 4 : 6),
          Text(
            text,
            style: TextStyle(
              color: const Color(0xFF375A4D),
              fontSize: compact ? 13 : 16,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _PointSlide extends StatelessWidget {
  final Map<String, dynamic> point;
  final int index;
  final bool compact;

  const _PointSlide({
    super.key,
    required this.point,
    required this.index,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final title = _pointDisplayTitle(
      point['judulKartu']?.toString() ?? 'Poin ${index + 1}',
    );
    final arabic = point['teksArab']?.toString() ?? '';
    final latin = point['teksLatin']?.toString() ?? '';
    final arti = point['arti']?.toString() ?? '';
    final penjelasan = point['penjelasanAnak']?.toString() ?? '';

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4 : 12,
        vertical: compact ? 4 : 8,
      ),
      child: SingleChildScrollView(
        child: Column(
          children: [
            _SlideTitle(title: title, compact: compact),
            SizedBox(height: compact ? 8 : 12),
            if (arabic.isNotEmpty) ...[
              _ArabicCard(text: arabic, compact: compact),
              SizedBox(height: compact ? 8 : 12),
            ],
            if (latin.isNotEmpty) ...[
              _InfoCard(
                label: 'Bacaan Latin',
                text: latin,
                color: const Color(0xFF6EC5F5),
                compact: compact,
              ),
              SizedBox(height: compact ? 8 : 12),
            ],
            if (arti.isNotEmpty) ...[
              _InfoCard(
                label: 'Artinya',
                text: arti,
                color: const Color(0xFF62D2A2),
                compact: compact,
              ),
              SizedBox(height: compact ? 8 : 12),
            ],
            Center(
              child: SingleChildScrollView(
                child: Text(
                  penjelasan.isEmpty
                      ? 'Penjelasan untuk poin ini belum tersedia.'
                      : penjelasan,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF375A4D),
                    fontSize: compact ? 16 : 22,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            SizedBox(height: compact ? 20 : 30),
          ],
        ),
      ),
    );
  }
}

String _materiDisplayTitle(String title) {
  return title
      .replaceAll(
        RegExp(r'\s*\(\s*Safinatun\s*Najah\s*\)', caseSensitive: false),
        '',
      )
      .trim();
}

String _pointDisplayTitle(String title) {
  return _materiDisplayTitle(title).trim();
}